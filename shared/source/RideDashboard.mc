using Toybox.Graphics;
using Toybox.Lang;
using Toybox.System;

module RideDashboard {
    // The Forerunner 245 display has four levels per RGB channel.
    const TEXT = 0xFFFFFF;
    const MUTED = 0xAAAAAA;
    const BLUE = 0x55AAFF;
    const YELLOW = 0xFFAA00;
    const FACE = 0x000000;
    const RULE = 0x555555;
    const GREEN = 0x55FF55;
    const RED = 0xFF5555;

    function drawFace(dc) {
        dc.setColor(TEXT, FACE);
        dc.clear();
        dc.setColor(RULE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawCircle(120, 120, 118);
        dc.setPenWidth(6);
        paintArc(dc, MUTED, 155, 126);
        paintArc(dc, BLUE, 121, 94);
        paintArc(dc, 0x55AA55, 90, 63);
        paintArc(dc, YELLOW, 59, 31);
        dc.setPenWidth(1);
    }

    function drawConnection(dc, status) {
        if (status == :connected) {
            label(dc, 120, 45, Graphics.FONT_TINY, "Connected", GREEN);
        } else if (status == :disconnected) {
            label(dc, 120, 45, Graphics.FONT_TINY, "Disconnected", YELLOW);
        } else {
            label(dc, 120, 45, Graphics.FONT_TINY, "Searching", MUTED);
        }
    }

    function drawClock(dc) {
        var clock = System.getClockTime();
        var minutes = clock.min.format("%02d");
        var time = System.getDeviceSettings().is24Hour
            ? clock.hour.format("%02d") + ":" + minutes
            : ((clock.hour + 11) % 12 + 1) + ":" + minutes + (clock.hour < 12 ? " AM" : " PM");
        label(dc, 120, 45, Graphics.FONT_TINY, time, TEXT);
    }

    function drawPower(dc, watts, average, cadence) {
        drawRules(dc);
        label(dc, 120, 63, Graphics.FONT_XTINY, "5s POWER", MUTED);
        drawPrimary(dc, watts == null ? null : watts.toString(), "W");
        drawMetric(dc, 70, "AVG POWER", reading(average));
        drawMetric(dc, 170, "CADENCE", reading(cadence));
    }

    function drawStats(dc, speed, heartRate, distance) {
        drawRules(dc);
        label(dc, 120, 63, Graphics.FONT_XTINY, "SPEED", MUTED);
        drawPrimary(dc, speed == null ? null : speed.format("%.1f"), "km/h");
        drawMetric(dc, 70, "5s HR (BPM)", reading(heartRate));
        drawMetric(dc, 170, "DISTANCE (KM)", distance.format("%.2f"));
    }

    function drawTimer(dc, milliseconds, recording) {
        var seconds = milliseconds / 1000;
        var elapsed = Lang.format("$1$:$2$:$3$", [
            (seconds / 3600).format("%02d"),
            ((seconds / 60) % 60).format("%02d"),
            (seconds % 60).format("%02d")
        ]);
        label(dc, 120, 206, Graphics.FONT_SMALL, elapsed, recording ? TEXT : MUTED);
        if (recording) {
            dc.setColor(RED, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(65, 206, 3);
        }
    }

    function drawCompact(dc, title, value, unit, background) {
        var foreground = background == Graphics.COLOR_BLACK ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        var x = dc.getWidth() / 2;
        var y = dc.getHeight() / 2;
        dc.setColor(foreground, background);
        dc.clear();
        label(dc, x, y - 12, Graphics.FONT_XTINY, title, foreground);
        label(dc, x, y + 12, Graphics.FONT_TINY, reading(value) + " " + unit, foreground);
    }

    function label(dc, x, y, font, text, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawRules(dc) {
        dc.setColor(RULE, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(22, 136, 217, 136);
        dc.drawLine(120, 136, 120, 196);
    }

    function drawMetric(dc, x, title, value) {
        label(dc, x, 147, Graphics.FONT_XTINY, title, MUTED);
        var font = value.length() > 5 ? Graphics.FONT_NUMBER_MILD : Graphics.FONT_NUMBER_MEDIUM;
        label(dc, x, 174, font, value, TEXT);
    }

    function drawPrimary(dc, value, unit) {
        var available = value != null;
        var font = available ? Graphics.FONT_NUMBER_HOT : Graphics.FONT_LARGE;
        value = reading(value);
        if (value.length() > 4 && dc.getTextWidthInPixels(value, font) > 150) {
            font = Graphics.FONT_NUMBER_MILD;
        }
        var valueWidth = dc.getTextWidthInPixels(value, font);
        var unitWidth = dc.getTextWidthInPixels(unit, Graphics.FONT_MEDIUM);
        var x = (240 - valueWidth - 5 - unitWidth) / 2;
        var valueBottom = available ? 140 : 128;
        dc.setColor(TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, valueBottom - dc.getFontHeight(font), font, value, Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(x + valueWidth + 5, 129 - dc.getFontHeight(Graphics.FONT_MEDIUM),
            Graphics.FONT_MEDIUM, unit, Graphics.TEXT_JUSTIFY_LEFT);
    }

    function paintArc(dc, color, start, end) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(120, 120, 109, Graphics.ARC_CLOCKWISE, start, end);
    }

    function reading(value) {
        return value == null ? "--" : value.toString();
    }
}
