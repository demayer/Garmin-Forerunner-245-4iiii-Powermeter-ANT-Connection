using Toybox.Application;
using Toybox.Attention;
using Toybox.System;
using Toybox.WatchUi;

class PowerRideApp extends Application.AppBase {
    private var _view;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        _view = new PowerRideView();
        return [_view, new PowerRideDelegate(_view)];
    }

    function onSettingsChanged() {
        if (_view != null) {
            _view.reloadSensorId();
        }
    }

    function onStop(state) {
        if (_view != null) {
            _view.shutdown();
        }
    }
}

class PowerRideDelegate extends WatchUi.BehaviorDelegate {
    private var _view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onSelect() {
        buttonFeedback();
        _view.select();
        return true;
    }

    function onBack() {
        buttonFeedback();
        return _view.back();
    }

    function onNextPage() {
        buttonFeedback();
        _view.changePageOrOption();
        return true;
    }

    function onPreviousPage() {
        buttonFeedback();
        _view.changePageOrOption();
        return true;
    }

    function onMenu() {
        if (_view.openSensorSettings()) {
            buttonFeedback();
        }
        return true;
    }

    private function buttonFeedback() {
        if (System.getDeviceSettings().vibrateOn && Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(35, 60)]);
        }
    }
}
