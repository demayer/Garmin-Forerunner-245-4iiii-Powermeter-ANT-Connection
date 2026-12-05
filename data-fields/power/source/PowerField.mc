using Toybox.Activity;
using Toybox.Application;
using Toybox.Attention;
using Toybox.FitContributor;
using Toybox.Graphics;
using Toybox.System;
using Toybox.WatchUi;

class PowerFieldApp extends Application.AppBase {
    private var _field;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        _field = new PowerField();
        return [_field];
    }

    function getSettingsView() {
        return SensorIdSettings.editor(method(:onSettingsChanged));
    }

    function onSettingsChanged() {
        if (_field != null) {
            _field.reloadSensorId();
        }
    }

    function onStop(state) {
        if (_field != null) {
            _field.close();
        }
    }
}

class PowerField extends WatchUi.DataField {
    private const METER_LOSS_MS = 10000;
    private var _meter;
    private var _power;
    private var _powerFit;
    private var _cadenceFit;
    private var _averagePowerFit;
    private var _averageCadenceFit;
    private var _averages;
    private var _cadence = null;
    private var _elapsed = 0;
    private var _timerState = Activity.TIMER_STATE_OFF;
    private var _connectionStatus = :searching;
    private var _seenInRide = false;
    private var _meterLost = false;

    function initialize() {
        DataField.initialize();
        _meter = new PowerMeter();
        _power = new RollingAverage(5); // The native activity calls compute once per second.
        _powerFit = createField("Power", 0, FitContributor.DATA_TYPE_UINT16, {
            :mesgType => FitContributor.MESG_TYPE_RECORD, :units => "W", :nativeNum => 7
        });
        _cadenceFit = createField("Cadence", 1, FitContributor.DATA_TYPE_UINT8, {
            :mesgType => FitContributor.MESG_TYPE_RECORD, :units => "rpm", :nativeNum => 4
        });
        _averagePowerFit = createField("Average Power", 2, FitContributor.DATA_TYPE_UINT16, {
            :mesgType => FitContributor.MESG_TYPE_SESSION, :units => "W", :nativeNum => 20
        });
        _averageCadenceFit = createField("Average Cadence", 4, FitContributor.DATA_TYPE_UINT8, {
            :mesgType => FitContributor.MESG_TYPE_SESSION, :units => "rpm", :nativeNum => 18
        });
        _averages = new MeterAverages();
    }

    function close() {
        _meter.close();
    }

    function reloadSensorId() {
        if (_meter.reloadSensorId()) {
            _power.sample(null);
            _cadence = null;
            _connectionStatus = :searching;
            _seenInRide = false;
            _meterLost = false;
        }
    }

    function compute(info) {
        var now = System.getTimer();
        _meter.updateChannel(now);
        var watts = _meter.power(now);
        _power.sample(watts);
        _cadence = _meter.cadence(now);
        _elapsed = info.timerTime == null ? 0 : info.timerTime;
        _timerState = info.timerState == null ? Activity.TIMER_STATE_OFF : info.timerState;
        var recording = _timerState == Activity.TIMER_STATE_ON;
        if (recording) {
            recordMeter(watts);
        }
        updateConnection(now, recording);
    }

    function onTimerReset() {
        _averages = new MeterAverages();
        _elapsed = 0;
        _timerState = Activity.TIMER_STATE_OFF;
        _seenInRide = false;
        _meterLost = false;
    }

    function onUpdate(dc) {
        var watts = _power.value();
        if (dc.getWidth() != 240 || dc.getHeight() != 240) {
            var title = _connectionStatus == :disconnected ? "Disconnected" : "5s POWER";
            RideDashboard.drawCompact(dc, title, watts, "W", getBackgroundColor());
            return;
        }
        RideDashboard.drawFace(dc);
        RideDashboard.drawConnection(dc, _connectionStatus);
        RideDashboard.drawPower(dc, watts, _averages.power(), _cadence);
        RideDashboard.drawTimer(dc, _elapsed, _timerState == Activity.TIMER_STATE_ON);
        if (_meterLost) {
            RideDashboard.label(dc, 120, 223, Graphics.FONT_XTINY, "Power meter lost", RideDashboard.YELLOW);
        } else if (_connectionStatus == :connected && _timerState == Activity.TIMER_STATE_OFF) {
            RideDashboard.label(dc, 120, 223, Graphics.FONT_XTINY, "Press START", RideDashboard.MUTED);
        }
    }

    private function recordMeter(watts) {
        _averages.sample(watts, _cadence);
        var averagePower = _averages.power();
        var averageCadence = _averages.cadence();
        _powerFit.setData(watts == null ? PowerMeter.NO_POWER : watts);
        _cadenceFit.setData(_cadence == null ? PowerMeter.NO_CADENCE : _cadence);
        _averagePowerFit.setData(averagePower == null ? PowerMeter.NO_POWER : averagePower);
        _averageCadenceFit.setData(averageCadence == null ? PowerMeter.NO_CADENCE : averageCadence);
    }

    private function updateConnection(now, recording) {
        var status = _meter.connectionStatus(now);
        if (status == :connected) {
            if (_connectionStatus != :connected && _timerState == Activity.TIMER_STATE_OFF) {
                meterFeedback();
            }
            _seenInRide = _seenInRide || recording;
            _meterLost = false;
        } else if (recording && _seenInRide && !_meterLost &&
                   now - _meter.lastPacketAt() > METER_LOSS_MS) {
            _meterLost = true;
            meterFeedback();
        }
        _connectionStatus = status;
    }

    private function meterFeedback() {
        var settings = System.getDeviceSettings();
        if (settings.tonesOn && Attention has :playTone) {
            Attention.playTone(Attention.TONE_LOUD_BEEP);
        }
        if (settings.vibrateOn && Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(60, 180)]);
        }
    }
}
