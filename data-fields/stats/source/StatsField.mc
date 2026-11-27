using Toybox.Activity;
using Toybox.Application;
using Toybox.Graphics;
using Toybox.WatchUi;

class StatsFieldApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [new StatsField()];
    }
}

class StatsField extends WatchUi.DataField {
    private var _heartRate;
    private var _speed = null;
    private var _distance = 0.0f;
    private var _elapsed = 0;
    private var _recording = false;

    function initialize() {
        DataField.initialize();
        _heartRate = new RollingAverage(5); // The native activity calls compute once per second.
    }

    function compute(info) {
        var bpm = info.currentHeartRate;
        _heartRate.sample(bpm != null && bpm > 0 && bpm < 255 ? bpm : null);
        var speed = info.currentSpeed;
        _speed = speed == null || speed < 0 ? null : speed * 3.6f;
        _distance = info.elapsedDistance == null ? 0.0f : info.elapsedDistance / 1000.0f;
        _elapsed = info.timerTime == null ? 0 : info.timerTime;
        _recording = info.timerState == Activity.TIMER_STATE_ON;
    }

    function onTimerReset() {
        _elapsed = 0;
        _distance = 0.0f;
        _recording = false;
    }

    function onUpdate(dc) {
        if (dc.getWidth() != 240 || dc.getHeight() != 240) {
            var speed = _speed == null ? null : _speed.format("%.1f");
            RideDashboard.drawCompact(dc, "SPEED", speed, "km/h", getBackgroundColor());
            return;
        }
        RideDashboard.drawFace(dc);
        RideDashboard.drawClock(dc);
        RideDashboard.drawStats(dc, _speed, _heartRate.value(), _distance);
        RideDashboard.drawTimer(dc, _elapsed, _recording);
        if (_speed == null) {
            RideDashboard.label(dc, 120, 223, Graphics.FONT_XTINY, "Waiting for GPS", RideDashboard.MUTED);
        }
    }
}
