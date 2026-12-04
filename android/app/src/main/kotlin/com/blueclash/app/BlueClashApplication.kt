package com.blueclash.app

import android.app.Application
import android.content.Context
import com.blueclash.common.GlobalState

class BlueClashApplication : Application() {
    override fun attachBaseContext(base: Context?) {
        super.attachBaseContext(base)
        GlobalState.init(this)
    }
}
