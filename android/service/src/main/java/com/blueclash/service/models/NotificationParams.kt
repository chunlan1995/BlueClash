package com.blueclash.service.models

data class NotificationParams(
    val title: String = "BlueClash",
    val stopText: String = "STOP",
    val onlyStatisticsProxy: Boolean = false,
    val showStopAction: Boolean = true,
)
