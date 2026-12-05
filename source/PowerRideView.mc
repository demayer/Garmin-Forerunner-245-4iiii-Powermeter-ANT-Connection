using Toybox.Attention;
using Toybox.Graphics;
using Toybox.Position;
using Toybox.Sensor;
using Toybox.System;
using Toybox.Timer;
using Toybox.WatchUi;

class PowerRideView extends WatchUi.View {
    private const TICK_MS = 250;
    private const AUTO_START_MS = 10000;
    private const START_BEEP_INTERVAL_MS = 400;
    private const METER_LOSS_MS = 10000;
    private const AUTO_SAVE_MS = 10000;
    private const GPS_TIMEOUT_MS = 3000;
    private const HEART_RATE_TIMEOUT_MS = 2500;
    private const POWER_PAGE = 0;
    private const STATS_PAGE = 1;

    private var _meter;
    private var _ride;
    private var _timer;
    private var _beepTimer;
    private var _timerStarted = false;
    private var _editingSensor = false;
    private var _power;
    private var _heartRate;
    private var _latestBpm = null;
    private var _heartRateAt = null;
    private var _page = POWER_PAGE;
    private var _gpsEnabled = false;
    private var _speedKmh = null;
    private var _speedAt = null;
    private var _meterWasConnected = false;
    private var _dialog = null;
    private var _autoStartAt = null;
    private var _discardSelected = false;
    private var _ignoredMeterPacket = null;
    private var _saveAt = null;
    private var _notice = null;
    private var _noticeAt = null;

    function initialize() {
        View.initialize();
        _meter = new PowerMeter();
        _ride = new RideRecorder();
        _timer = new Timer.Timer();
        _beepTimer = new Timer.Timer();
        _power = new RollingAverage(20); // Power is sampled every 250 ms.
        _heartRate = new RollingAverage(5); // Sensor events arrive once a second.
    }

    function onShow() {
        _editingSensor = false;
        if (!_timerStarted) {
            _timerStarted = true;
            Sensor.setEnabledSensors([Sensor.SENSOR_HEARTRATE]);
            Sensor.enableSensorEvents(method(:onHeartRate));
            _timer.start(method(:tick), TICK_MS, true);
            tick();
        }
    }

    function shutdown() {
        if (_timerStarted) {
            _timer.stop();
            _beepTimer.stop();
        }
        _meter.close();
        if (_ride.isActive()) {
            _ride.finish(true);
        }
        setGps(false);
        Sensor.enableSensorEvents(null);
        Sensor.setEnabledSensors([]);
    }

    function tick() {
        var now = System.getTimer();
        _meter.updateChannel(now);
        var watts = _meter.power(now);
        var rpm = _meter.cadence(now);
        _power.sample(watts);
        _ride.sample(watts, rpm, currentHeartRate(now));
        if (!_editingSensor) {
            updateAutoStart(now);
        }
        if (_saveAt != null && now - _saveAt >= 0) {
            finishRide(true);
        } else if (_ride.isRecording()) {
            var lastPacket = _meter.lastPacketAt();
            if (lastPacket != null && lastPacket != _ignoredMeterPacket &&
                now - lastPacket > METER_LOSS_MS) {
                openFinish(true);
            }
        }
        WatchUi.requestUpdate();
    }

    function onHeartRate(info) {
        var now = System.getTimer();
        if (_heartRateAt != null && now - _heartRateAt >= HEART_RATE_TIMEOUT_MS) {
            _heartRate.sample(null);
        }
        var bpm = info == null ? null : info.heartRate;
        _latestBpm = bpm != null && bpm > 0 && bpm < 255 ? bpm : null;
        _heartRate.sample(_latestBpm);
        _heartRateAt = now;
    }

    private function currentHeartRate(now) {
        return _heartRateAt != null && now - _heartRateAt < HEART_RATE_TIMEOUT_MS ? _latestBpm : null;
    }

    private function setGps(enabled) {
        if (_gpsEnabled != enabled) {
            _gpsEnabled = enabled;
            _speedKmh = null;
            _speedAt = null;
            if (enabled) {
                Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
            } else {
                Position.enableLocationEvents(Position.LOCATION_DISABLE, null);
            }
        }
    }

    function onPosition(info) {
        var hasFix = _gpsEnabled && info != null && info.accuracy >= Position.QUALITY_USABLE;
        var speed = hasFix ? info.speed : null;
        if (speed != null && speed >= 0) {
            _speedKmh = speed * 3.6f;
            _speedAt = System.getTimer();
        } else {
            _speedKmh = null;
        }
    }

    private function updateAutoStart(now) {
        var connected = _meter.isConnected(now);
        var justConnected = connected && !_meterWasConnected;
        _meterWasConnected = connected;
        if (_dialog == :autoStart) {
            if (!connected) {
                clearAutoStart();
            } else if (now - _autoStartAt >= 0) {
                if (startRide()) {
                    playBeep(System.getDeviceSettings(), true);
                }
            }
        } else if (justConnected && _dialog == null && !_ride.isActive()) {
            _dialog = :autoStart;
            _autoStartAt = now + AUTO_START_MS;
            var settings = System.getDeviceSettings();
            playBeep(settings, false);
            if (settings.vibrateOn && Attention has :vibrate) {
                Attention.vibrate([new Attention.VibeProfile(60, 180)]);
            }
        }
    }

    private function playBeep(settings, twice) {
        if (settings.tonesOn && Attention has :playTone) {
            Attention.playTone(Attention.TONE_LOUD_BEEP);
            if (twice) {
                _beepTimer.start(method(:playSecondBeep), START_BEEP_INTERVAL_MS, false);
            }
        }
    }

    function playSecondBeep() {
        playBeep(System.getDeviceSettings(), false);
    }

    private function clearAutoStart() {
        _dialog = null;
        _autoStartAt = null;
    }

    private function startRide() {
        clearAutoStart();
        setGps(true);
        if (_ride.start()) {
            var now = System.getTimer();
            _ignoredMeterPacket = _meter.isConnected(now) ? null : _meter.lastPacketAt();
            _ride.sample(_meter.power(now), _meter.cadence(now), currentHeartRate(now));
            _notice = null;
            return true;
        }
        setGps(_page != POWER_PAGE);
        showNotice("Could not start");
        return false;
    }

    function select() {
        if (_dialog == :finish) {
            finishRide(!_discardSelected);
        } else if (_dialog == :autoStart) {
            clearAutoStart();
        } else if (_ride.isRecording()) {
            openFinish(false);
        } else {
            startRide();
        }
        WatchUi.requestUpdate();
    }

    function back() {
        if (_dialog == :finish) {
            _saveAt = null;
            if (_ride.resume()) {
                _dialog = null;
                _notice = null;
            } else {
                showNotice("Could not resume");
            }
        } else if (_dialog == :autoStart) {
            clearAutoStart();
        } else if (_ride.isRecording()) {
            openFinish(false);
        } else {
            return false;
        }
        WatchUi.requestUpdate();
        return true;
    }

    function changePageOrOption() {
        if (_dialog == :finish) {
            _discardSelected = !_discardSelected;
        } else if (_dialog == null) {
            _page = _page == POWER_PAGE ? STATS_PAGE : POWER_PAGE;
            setGps(_page == STATS_PAGE || _ride.isActive());
        }
        WatchUi.requestUpdate();
    }

    function openSensorSettings() {
        if (_dialog != null) {
            return false;
        }
        var editor = SensorIdSettings.editor(method(:reloadSensorId));
        _editingSensor = true;
        WatchUi.pushView(editor[0], editor[1], WatchUi.SLIDE_IMMEDIATE);
        return true;
    }

    function reloadSensorId() {
        if (_meter.reloadSensorId()) {
            _power.sample(null);
            _meterWasConnected = false;
            if (_dialog == :autoStart) {
                clearAutoStart();
            }
            WatchUi.requestUpdate();
        }
    }

    private function openFinish(autoSave) {
        if (_ride.pause()) {
            _dialog = :finish;
            _discardSelected = false;
            _notice = null;
            _saveAt = autoSave ? System.getTimer() + AUTO_SAVE_MS : null;
            if (autoSave) {
                _ignoredMeterPacket = _meter.lastPacketAt();
            }
        } else {
            showNotice("Could not stop");
        }
    }

    private function finishRide(save) {
        _saveAt = null;
        if (_ride.finish(save)) {
            _dialog = null;
            _page = POWER_PAGE;
            setGps(false);
            // A connection already present at the end of a ride belongs to that ride.
            _meterWasConnected = _meter.isConnected(System.getTimer());
            showNotice(save ? "Ride saved" : "Ride discarded");
        } else {
            showNotice(save ? "Could not save" : "Could not discard");
        }
    }

    private function showNotice(text) {
        _notice = text;
        _noticeAt = System.getTimer();
    }

    function onUpdate(dc) {
        var now = System.getTimer();
        RideDashboard.drawFace(dc);
        if (_page == STATS_PAGE) {
            RideDashboard.drawClock(dc);
        } else {
            RideDashboard.drawConnection(dc, _meter.connectionStatus(now));
        }

        if (_dialog != null) {
            drawDialog(dc, now);
        } else {
            drawDashboard(dc, now);
        }
    }

    private function drawDashboard(dc, now) {
        var speed = _speedAt != null && now - _speedAt < GPS_TIMEOUT_MS ? _speedKmh : null;
        if (_page == STATS_PAGE) {
            var heartRate = currentHeartRate(now) == null ? null : _heartRate.value();
            RideDashboard.drawStats(dc, speed, heartRate, _ride.distanceKm());
        } else {
            RideDashboard.drawPower(dc, _power.value(), _ride.averagePower(), _meter.cadence(now));
        }

        RideDashboard.drawTimer(dc, _ride.elapsedMs(now), _ride.isRecording());

        if (_notice != null && now - _noticeAt < 4000) {
            RideDashboard.label(dc, 120, 223, Graphics.FONT_XTINY, _notice, RideDashboard.TEXT);
        } else if (_page == STATS_PAGE && speed == null) {
            RideDashboard.label(dc, 120, 223, Graphics.FONT_XTINY, "Waiting for GPS", RideDashboard.MUTED);
        }
    }

    private function drawDialog(dc, now) {
        if (_dialog == :autoStart) {
            RideDashboard.label(dc, 120, 83, Graphics.FONT_LARGE, "Auto Start", RideDashboard.TEXT);
            RideDashboard.label(dc, 120, 123, Graphics.FONT_LARGE,
                secondsRemaining(_autoStartAt, now) + "s", RideDashboard.YELLOW);
            drawOption(dc, 164, "Cancel", true);
            return;
        }

        var title = _saveAt == null ? "Finish ride?" : "Power meter lost";
        RideDashboard.label(dc, 120, 79, Graphics.FONT_LARGE, title, RideDashboard.TEXT);
        drawOption(dc, 112, "Save", !_discardSelected);
        drawOption(dc, 146, "Discard", _discardSelected);
        if (_saveAt != null) {
            RideDashboard.label(dc, 120, 175, Graphics.FONT_TINY,
                "Auto-save in " + secondsRemaining(_saveAt, now) + "s", RideDashboard.YELLOW);
        } else if (_notice != null && now - _noticeAt < 4000) {
            RideDashboard.label(dc, 120, 175, Graphics.FONT_TINY, _notice, RideDashboard.YELLOW);
        }
    }

    private function secondsRemaining(deadline, now) {
        var remaining = deadline - now;
        return remaining > 0 ? (remaining + 999) / 1000 : 0;
    }

    private function drawOption(dc, y, text, selected) {
        if (selected) {
            dc.setColor(RideDashboard.BLUE, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(44, y - 16, 152, 33, 7);
        }
        RideDashboard.label(dc, 120, y, Graphics.FONT_SMALL, text,
            selected ? RideDashboard.TEXT : RideDashboard.MUTED);
    }
}
