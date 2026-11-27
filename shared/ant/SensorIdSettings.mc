using Toybox.Application;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.WatchUi;

module SensorIdSettings {
    const KEY = "AntSensorId";
    const DEFAULT_ID = 21173; // Also the default in sensor-settings.xml.

    function isValid(value) {
        // ANT reserves zero for wildcard search and 65535 as a device number.
        return value instanceof Lang.Number && value >= 1 && value <= 65534;
    }

    function read() {
        var value = Application.Properties.getValue(KEY);
        return isValid(value) ? value : DEFAULT_ID;
    }

    function editor(onSaved) {
        var view = new SensorIdView(read());
        return [view, new SensorIdDelegate(view, onSaved)];
    }
}

class SensorIdView extends WatchUi.View {
    private var _places = [10000, 1000, 100, 10, 1];
    private var _active = 0;
    private var _value;
    private var _invalid = false;

    function initialize(value) {
        View.initialize();
        _value = value;
    }

    function changeDigit(direction) {
        var place = _places[_active];
        var digit = (_value / place) % 10;
        _value += (((digit + direction + 10) % 10) - digit) * place;
        _invalid = false;
        WatchUi.requestUpdate();
    }

    function advance() {
        if (_active < _places.size() - 1) {
            _active += 1;
        } else if (SensorIdSettings.isValid(_value)) {
            return _value;
        } else {
            _active = 0;
            _invalid = true;
        }
        WatchUi.requestUpdate();
        return null;
    }

    function onUpdate(dc) {
        dc.clearClip();
        RideDashboard.drawFace(dc);
        RideDashboard.label(dc, 120, 60, Graphics.FONT_SMALL, "ANT+ sensor ID", RideDashboard.TEXT);
        for (var i = 0; i < _places.size(); i += 1) {
            var x = 52 + i * 34;
            if (i == _active) {
                dc.setColor(RideDashboard.BLUE, Graphics.COLOR_TRANSPARENT);
                dc.drawRoundedRectangle(x - 16, 92, 32, 54, 6);
            }
            var digit = ((_value / _places[i]) % 10).toString();
            RideDashboard.label(dc, x, 119, Graphics.FONT_NUMBER_MEDIUM, digit,
                i == _active ? RideDashboard.TEXT : RideDashboard.MUTED);
        }
        var hint = _invalid ? "Use 1-65534" : "UP/DOWN changes digit";
        RideDashboard.label(dc, 120, 162, Graphics.FONT_XTINY, hint,
            _invalid ? RideDashboard.YELLOW : RideDashboard.MUTED);
        var action = _active == _places.size() - 1 ? "START saves" : "START next";
        RideDashboard.label(dc, 120, 188, Graphics.FONT_XTINY, action + "   BACK cancels", RideDashboard.TEXT);
    }
}

class SensorIdDelegate extends WatchUi.BehaviorDelegate {
    private var _view;
    private var _onSaved;

    function initialize(view, onSaved) {
        BehaviorDelegate.initialize();
        _view = view;
        _onSaved = onSaved;
    }

    function onPreviousPage() {
        _view.changeDigit(1);
        return true;
    }

    function onNextPage() {
        _view.changeDigit(-1);
        return true;
    }

    function onSelect() {
        var value = _view.advance();
        if (value != null) {
            Application.Properties.setValue(SensorIdSettings.KEY, value);
            _onSaved.invoke();
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
        return true;
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}
