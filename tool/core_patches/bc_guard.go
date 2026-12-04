package statistic

import (
	"encoding/json"
	"io"
	"net"
	"net/netip"
	"os"
	"path/filepath"
	"strings"
	"sync"
	stdAtomic "sync/atomic"
	"time"

	C "github.com/metacubex/mihomo/constant"
)

type bcPlainReader struct {
	io.Reader
}

type bcPlainWriter struct {
	io.Writer
}

type bcRuleJson struct {
	ID       string `json:"id"`
	Target   string `json:"target"`
	Kind     string `json:"kind"`
	Enabled  bool   `json:"enabled"`
	UpKbps   int64  `json:"upKbps"`
	DownKbps int64  `json:"downKbps"`
}

type bcConfigJson struct {
	Enabled    bool         `json:"enabled"`
	ResetEpoch int64        `json:"resetEpoch"`
	Rules      []bcRuleJson `json:"rules"`
}

type bcRateBucket struct {
	mu       sync.Mutex
	rateBps  float64
	burst    float64
	tokens   float64
	lastTime time.Time
}

func newBcRateBucket(kbps int64) *bcRateBucket {
	if kbps <= 0 {
		return nil
	}
	bps := float64(kbps) * 1024.0
	burst := bps * 0.35
	if burst < 4096 {
		burst = 4096
	}
	return &bcRateBucket{
		rateBps:  bps,
		burst:    burst,
		tokens:   burst,
		lastTime: time.Now(),
	}
}

func (b *bcRateBucket) wait(n int) {
	if b == nil || n <= 0 {
		return
	}
	need := float64(n)
	b.mu.Lock()
	now := time.Now()
	elapsed := now.Sub(b.lastTime).Seconds()
	if elapsed > 0 {
		b.tokens += elapsed * b.rateBps
		if b.tokens > b.burst {
			b.tokens = b.burst
		}
		b.lastTime = now
	}
	var sleepDur time.Duration
	if b.tokens >= need {
		b.tokens -= need
	} else {
		deficit := need - b.tokens
		b.tokens = -deficit
		sec := deficit / b.rateBps
		if sec > 2.5 {
			sec = 2.5
		}
		sleepDur = time.Duration(sec * float64(time.Second))
		b.lastTime = now.Add(sleepDur)
	}
	b.mu.Unlock()
	if sleepDur > 0 {
		time.Sleep(sleepDur)
	}
}

type bcRuleStat struct {
	bytes stdAtomic.Int64
	hits  stdAtomic.Int64
}

type bcCompiledRule struct {
	id         string
	kind       string
	domain     string
	ip         netip.Addr
	prefix     netip.Prefix
	upKbps     int64
	downKbps   int64
	upBucket   *bcRateBucket
	downBucket *bcRateBucket
	stat       *bcRuleStat
}

func (r *bcCompiledRule) chunkCap(kbps int64) int {
	if kbps <= 0 {
		return 16384
	}
	c := int(kbps * 256)
	if c < 1024 {
		return 1024
	}
	if c > 32768 {
		return 32768
	}
	return c
}

func (r *bcCompiledRule) addBlocked(n int64, hit bool) {
	if r == nil || r.stat == nil {
		return
	}
	if n > 0 {
		r.stat.bytes.Add(n)
	}
	if hit {
		r.stat.hits.Add(1)
	}
	bcMaybeFlushStats()
}

type bcGuardSnap struct {
	enabled    bool
	resetEpoch int64
	modTimeNs  int64
	rules      []*bcCompiledRule
}

var (
	bcSnapPtr       stdAtomic.Pointer[bcGuardSnap]
	bcLastCheckNs   stdAtomic.Int64
	bcLastFlushNs   stdAtomic.Int64
	bcFlushRunning  stdAtomic.Bool
	bcReloadMu      sync.Mutex
	bcStatsMu       sync.Mutex
	bcStatsById     = map[string]*bcRuleStat{}
	bcLastResetSeen int64
)

func bcConfigFilePath() string {
	return filepath.Join(C.Path.HomeDir(), "blueclash_blacklist.json")
}

func bcStatsFilePath() string {
	return filepath.Join(C.Path.HomeDir(), "blueclash_blacklist_stats.json")
}

func bcGetOrCreateStat(id string) *bcRuleStat {
	bcStatsMu.Lock()
	defer bcStatsMu.Unlock()
	st, ok := bcStatsById[id]
	if !ok {
		st = &bcRuleStat{}
		bcStatsById[id] = st
	}
	return st
}

func bcResetAllStatsLocked() {
	for _, st := range bcStatsById {
		st.bytes.Store(0)
		st.hits.Store(0)
	}
}

func bcLoadSnapIfNeeded() *bcGuardSnap {
	nowNs := time.Now().UnixNano()
	cur := bcSnapPtr.Load()
	lastChk := bcLastCheckNs.Load()
	if cur != nil && nowNs-lastChk < int64(400*time.Millisecond) {
		return cur
	}
	if !bcLastCheckNs.CompareAndSwap(lastChk, nowNs) && cur != nil {
		return cur
	}

	bcReloadMu.Lock()
	defer bcReloadMu.Unlock()

	cfgPath := bcConfigFilePath()
	fi, err := os.Stat(cfgPath)
	if err != nil {
		empty := &bcGuardSnap{enabled: false}
		bcSnapPtr.Store(empty)
		return empty
	}
	mtime := fi.ModTime().UnixNano()
	if cur != nil && cur.modTimeNs == mtime {
		return cur
	}

	raw, err := os.ReadFile(cfgPath)
	if err != nil {
		if cur != nil {
			return cur
		}
		empty := &bcGuardSnap{enabled: false, modTimeNs: mtime}
		bcSnapPtr.Store(empty)
		return empty
	}

	var parsed bcConfigJson
	if err := json.Unmarshal(raw, &parsed); err != nil {
		if cur != nil {
			return cur
		}
		empty := &bcGuardSnap{enabled: false, modTimeNs: mtime}
		bcSnapPtr.Store(empty)
		return empty
	}

	bcStatsMu.Lock()
	if parsed.ResetEpoch > bcLastResetSeen {
		bcLastResetSeen = parsed.ResetEpoch
		bcResetAllStatsLocked()
		go bcWriteStatsFileNow()
	}
	bcStatsMu.Unlock()

	compiled := make([]*bcCompiledRule, 0, len(parsed.Rules))
	for _, rj := range parsed.Rules {
		if !rj.Enabled {
			continue
		}
		if rj.UpKbps < 0 && rj.DownKbps < 0 {
			continue
		}
		t := strings.TrimSpace(strings.ToLower(rj.Target))
		t = strings.TrimSuffix(t, ".")
		if t == "" {
			continue
		}
		cr := &bcCompiledRule{
			id:         rj.ID,
			kind:       strings.ToUpper(strings.TrimSpace(rj.Kind)),
			upKbps:     rj.UpKbps,
			downKbps:   rj.DownKbps,
			upBucket:   newBcRateBucket(rj.UpKbps),
			downBucket: newBcRateBucket(rj.DownKbps),
			stat:       bcGetOrCreateStat(rj.ID),
		}
		switch cr.kind {
		case "CIDR":
			pfx, perr := netip.ParsePrefix(t)
			if perr != nil {
				continue
			}
			cr.prefix = pfx.Masked()
		case "IP":
			addr, aerr := netip.ParseAddr(t)
			if aerr != nil {
				continue
			}
			cr.ip = addr.Unmap()
		case "SUFFIX":
			bare := strings.TrimPrefix(strings.TrimPrefix(t, "*."), ".")
			if bare == "" {
				continue
			}
			cr.domain = bare
		default:
			cr.kind = "DOM"
			cr.domain = strings.TrimPrefix(strings.TrimPrefix(t, "*."), ".")
		}
		compiled = append(compiled, cr)
	}

	next := &bcGuardSnap{
		enabled:    parsed.Enabled && len(compiled) > 0,
		resetEpoch: parsed.ResetEpoch,
		modTimeNs:  mtime,
		rules:      compiled,
	}
	bcSnapPtr.Store(next)
	return next
}

func bcMatchMetadata(m *C.Metadata) *bcCompiledRule {
	if m == nil {
		return nil
	}
	snap := bcLoadSnapIfNeeded()
	if snap == nil || !snap.enabled || len(snap.rules) == 0 {
		return nil
	}

	h1 := strings.TrimSuffix(strings.ToLower(strings.TrimSpace(m.Host)), ".")
	h2 := strings.TrimSuffix(strings.ToLower(strings.TrimSpace(m.SniffHost)), ".")
	var dstAddr netip.Addr
	if m.DstIP.IsValid() {
		dstAddr = m.DstIP.Unmap()
	} else if m.RemoteDst != "" {
		hostPart := m.RemoteDst
		if sh, _, err := net.SplitHostPort(m.RemoteDst); err == nil {
			hostPart = sh
		}
		if a, err := netip.ParseAddr(hostPart); err == nil {
			dstAddr = a.Unmap()
		}
	}

	for _, r := range snap.rules {
		switch r.kind {
		case "IP":
			if dstAddr.IsValid() && dstAddr == r.ip {
				return r
			}
		case "CIDR":
			if dstAddr.IsValid() && r.prefix.Contains(dstAddr) {
				return r
			}
		case "SUFFIX":
			if h1 != "" && (h1 == r.domain || strings.HasSuffix(h1, "."+r.domain)) {
				return r
			}
			if h2 != "" && (h2 == r.domain || strings.HasSuffix(h2, "."+r.domain)) {
				return r
			}
		case "DOM":
			if (h1 != "" && h1 == r.domain) || (h2 != "" && h2 == r.domain) {
				return r
			}
		}
	}
	return nil
}

func bcMaybeFlushStats() {
	nowNs := time.Now().UnixNano()
	last := bcLastFlushNs.Load()
	if nowNs-last < int64(1500*time.Millisecond) {
		return
	}
	if !bcLastFlushNs.CompareAndSwap(last, nowNs) {
		return
	}
	if !bcFlushRunning.CompareAndSwap(false, true) {
		return
	}
	go func() {
		defer bcFlushRunning.Store(false)
		bcWriteStatsFileNow()
	}()
}

func bcWriteStatsFileNow() {
	type statOut struct {
		Bytes int64 `json:"bytes"`
		Hits  int64 `json:"hits"`
	}
	out := map[string]statOut{}
	bcStatsMu.Lock()
	for id, st := range bcStatsById {
		if id == "" {
			continue
		}
		b := st.bytes.Load()
		h := st.hits.Load()
		if b > 0 || h > 0 {
			out[id] = statOut{Bytes: b, Hits: h}
		}
	}
	bcStatsMu.Unlock()

	data, err := json.Marshal(out)
	if err != nil {
		return
	}
	p := bcStatsFilePath()
	tmp := p + ".tmp"
	if err := os.WriteFile(tmp, data, 0644); err == nil {
		_ = os.Rename(tmp, p)
	}
}

func (tt *tcpTracker) bcRule() *bcCompiledRule {
	return bcMatchMetadata(tt.Metadata)
}

func (ut *udpTracker) bcRule() *bcCompiledRule {
	return bcMatchMetadata(ut.Metadata)
}

func bcTcpRead(tt *tcpTracker, b []byte) (int, error) {
	r := tt.bcRule()
	if r == nil || r.downKbps < 0 {
		return tt.Conn.Read(b)
	}
	if r.downKbps == 0 {
		if r.upKbps == 0 || tt.DownloadTotal.Load() > 2048 {
			r.addBlocked(int64(len(b)), true)
			_ = tt.Conn.Close()
			return 0, io.EOF
		}
		return tt.Conn.Read(b)
	}
	capLen := r.chunkCap(r.downKbps)
	if len(b) > capLen {
		b = b[:capLen]
	}
	n, err := tt.Conn.Read(b)
	if n > 0 {
		r.downBucket.wait(n)
		r.addBlocked(int64(n), false)
	}
	return n, err
}

func bcTcpWrite(tt *tcpTracker, b []byte) (int, error) {
	r := tt.bcRule()
	if r == nil || r.upKbps < 0 {
		return tt.Conn.Write(b)
	}
	if r.upKbps == 0 {
		if r.downKbps == 0 || tt.UploadTotal.Load()+int64(len(b)) > 6144 {
			r.addBlocked(int64(len(b)), true)
			_ = tt.Conn.Close()
			return 0, net.ErrClosed
		}
		return tt.Conn.Write(b)
	}
	step := r.chunkCap(r.upKbps)
	written := 0
	for written < len(b) {
		end := written + step
		if end > len(b) {
			end = len(b)
		}
		chunk := b[written:end]
		r.upBucket.wait(len(chunk))
		n, err := tt.Conn.Write(chunk)
		if n > 0 {
			written += n
			r.addBlocked(int64(n), false)
		}
		if err != nil {
			return written, err
		}
		if n < len(chunk) {
			break
		}
	}
	return written, nil
}
