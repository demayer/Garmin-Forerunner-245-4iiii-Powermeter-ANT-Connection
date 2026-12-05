using Toybox.Activity;
using Toybox.ActivityRecording;
using Toybox.FitContributor;
using Toybox.System;

class RideRecorder {
    private const NO_HEART_RATE = 0xFF;
    private var _session = null;
    private var _powerField = null;
    private var _cadenceField = null;
    private var _averagePowerField = null;
    private var _averageCadenceField = null;
    private var _averages;
    private var _heartRateField = null;
    private var _startAt = null;
    private var _elapsed = 0;
    private var _distance = 0.0f;
    private var _lastPower = null;
    private var _lastCadence = null;
    private var _lastHeartRate = null;

    function start() {
        reset();
        try {
            _session = ActivityRecording.createSession({
                :name => "Power Ride",
                :sport => ActivityRecording.SPORT_CYCLING
            });
            // Native FIT field numbers identify equivalent standard metrics in the developer data.
            _powerField = _session.createField("Power", 0, FitContributor.DATA_TYPE_UINT16, {
                :mesgType => FitContributor.MESG_TYPE_RECORD, :units => "W", :nativeNum => 7
            });
            _cadenceField = _session.createField("Cadence", 1, FitContributor.DATA_TYPE_UINT8, {
                :mesgType => FitContributor.MESG_TYPE_RECORD, :units => "rpm", :nativeNum => 4
            });
            _averagePowerField = _session.createField("Average Power", 2, FitContributor.DATA_TYPE_UINT16, {
                :mesgType => FitContributor.MESG_TYPE_SESSION, :units => "W", :nativeNum => 20
            });
            _heartRateField = _session.createField("Heart Rate", 3, FitContributor.DATA_TYPE_UINT8, {
                :mesgType => FitContributor.MESG_TYPE_RECORD, :units => "bpm", :nativeNum => 3
            });
            _averageCadenceField = _session.createField("Average Cadence", 4, FitContributor.DATA_TYPE_UINT8, {
                :mesgType => FitContributor.MESG_TYPE_SESSION, :units => "rpm", :nativeNum => 18
            });
            if (resume()) {
                return true;
            }
        } catch (error) {
            System.println("Power Ride FIT setup: " + error.getErrorMessage());
        }
        if (_session != null) {
            _session.discard();
        }
        reset();
        return false;
    }

    function isActive() {
        return _session != null;
    }

    function isRecording() {
        return _startAt != null;
    }

    function resume() {
        if (_session == null || !_session.start()) {
            return false;
        }
        _startAt = System.getTimer();
        _lastPower = null;
        _lastCadence = null;
        _lastHeartRate = null;
        return true;
    }

    function pause() {
        if (!isRecording()) {
            return true;
        }
        updateDistance();
        if (!_session.stop()) {
            return false;
        }
        _elapsed = elapsedMs(System.getTimer());
        _startAt = null;
        return true;
    }

    function elapsedMs(now) {
        return _startAt == null ? _elapsed : _elapsed + (now - _startAt);
    }

    function distanceKm() {
        return _distance / 1000.0f;
    }

    function sample(watts, rpm, bpm) {
        if (!isRecording()) {
            return;
        }
        updateDistance();
        _averages.sample(watts, rpm);
        // FIT's unsigned invalid values clear a stale reading during a dropout.
        var fitPower = watts == null ? PowerMeter.NO_POWER : watts;
        var fitCadence = rpm == null ? PowerMeter.NO_CADENCE : rpm;
        var fitHeartRate = bpm == null ? NO_HEART_RATE : bpm;
        if (fitPower != _lastPower) {
            _powerField.setData(fitPower);
            _lastPower = fitPower;
        }
        if (fitCadence != _lastCadence) {
            _cadenceField.setData(fitCadence);
            _lastCadence = fitCadence;
        }
        if (fitHeartRate != _lastHeartRate) {
            _heartRateField.setData(fitHeartRate);
            _lastHeartRate = fitHeartRate;
        }
    }

    function averagePower() {
        return _averages == null ? null : _averages.power();
    }

    function finish(save) {
        if (_session == null || !pause()) {
            return false;
        }
        if (save) {
            var averagePower = _averages.power();
            var averageCadence = _averages.cadence();
            if (averagePower != null) {
                _averagePowerField.setData(averagePower);
            }
            if (averageCadence != null) {
                _averageCadenceField.setData(averageCadence);
            }
            if (!_session.save()) {
                return false;
            }
        } else if (!_session.discard()) {
            return false;
        }
        reset();
        return true;
    }

    private function updateDistance() {
        var info = Activity.getActivityInfo();
        if (info != null && info.elapsedDistance != null) {
            _distance = info.elapsedDistance;
        }
    }

    private function reset() {
        _session = null;
        _powerField = null;
        _cadenceField = null;
        _averagePowerField = null;
        _averageCadenceField = null;
        _averages = new MeterAverages();
        _heartRateField = null;
        _startAt = null;
        _elapsed = 0;
        _distance = 0.0f;
        _lastPower = null;
        _lastCadence = null;
        _lastHeartRate = null;
    }
}
