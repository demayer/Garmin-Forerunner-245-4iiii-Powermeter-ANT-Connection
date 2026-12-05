using Toybox.Ant;
using Toybox.System;

class PowerMeter {
    const NO_POWER = 0xFFFF;
    const NO_CADENCE = 0xFF;

    private const POWER_ONLY_PAGE = 0x10;
    private const PACKET_TIMEOUT_MS = 4000;
    private const EVENT_TIMEOUT_MS = 3250;
    private const RETRY_MS = 2000;

    private var _channel = null;
    private var _deviceNumber;
    private var _channelClosed = true;
    private var _lastAttempt = null;
    private var _lastPacket = null;
    private var _lastEventAt = null;
    private var _eventCount = null;
    private var _watts = null;
    private var _rpm = null;

    function initialize() {
        _deviceNumber = SensorIdSettings.read();
    }

    function reloadSensorId() {
        var deviceNumber = SensorIdSettings.read();
        if (deviceNumber == _deviceNumber) {
            return false;
        }
        close();
        _deviceNumber = deviceNumber;
        _lastAttempt = null;
        return true;
    }

    function updateChannel(now) {
        if (!_channelClosed || (_lastAttempt != null && now - _lastAttempt < RETRY_MS)) {
            return;
        }

        _lastAttempt = now;
        try {
            if (_channel == null) {
                var assignment = new Ant.ChannelAssignment(Ant.CHANNEL_TYPE_RX_NOT_TX, Ant.NETWORK_PLUS);
                _channel = new Ant.GenericChannel(method(:onMessage), assignment);
            }
            // Reapply the selected ID and wildcard transmission type on every search.
            var config = new Ant.DeviceConfig({
                :deviceNumber => _deviceNumber,
                :deviceType => 11,
                :transmissionType => 0,
                :messagePeriod => 8182,
                :radioFrequency => 57,
                :searchTimeoutLowPriority => 12,
                :searchTimeoutHighPriority => 0
            });
            if (_channel.setDeviceConfig(config) && _channel.open()) {
                _channelClosed = false;
            }
        } catch (error) {
            System.println("Power Ride ANT+ setup: " + error.getErrorMessage());
        }
    }

    function close() {
        if (_channel != null) {
            if (!_channelClosed) {
                _channel.close();
            }
            _channel.release();
            _channel = null;
        }
        _channelClosed = true;
        _lastPacket = null;
        clearReading();
    }

    function onMessage(message) {
        var payload = message.getPayload();
        if (message.messageId == Ant.MSG_ID_BROADCAST_DATA ||
            message.messageId == Ant.MSG_ID_ACKNOWLEDGED_DATA) {
            acceptPowerPage(payload, System.getTimer());
        } else if (message.messageId == Ant.MSG_ID_CHANNEL_RESPONSE_EVENT &&
                   payload.size() >= 2 && payload[0] == Ant.MSG_ID_RF_EVENT) {
            if (payload[1] == Ant.MSG_CODE_EVENT_CHANNEL_CLOSED ||
                payload[1] == Ant.MSG_CODE_EVENT_RX_SEARCH_TIMEOUT) {
                _channelClosed = true;
                _lastAttempt = System.getTimer();
                clearReading();
            } else if (payload[1] == Ant.MSG_CODE_EVENT_RX_FAIL_GO_TO_SEARCH) {
                clearReading();
            }
        }
    }

    function acceptPowerPage(payload, now) {
        if (payload.size() != 8 || payload[0] != POWER_ONLY_PAGE) {
            return;
        }
        var count = payload[1];
        if (!isConnected(now) || count != _eventCount) {
            _eventCount = count;
            _lastEventAt = now;
        }
        _lastPacket = now;
        var watts = payload[6] | (payload[7] << 8);
        _watts = watts == NO_POWER ? null : watts;
        _rpm = payload[3] == NO_CADENCE ? null : payload[3];
    }

    function isConnected(now) {
        return _lastEventAt != null && now - _lastPacket < PACKET_TIMEOUT_MS;
    }

    function connectionStatus(now) {
        if (isConnected(now)) {
            return :connected;
        }
        return _lastPacket == null ? :searching : :disconnected;
    }

    function lastPacketAt() {
        return _lastPacket;
    }

    function power(now) {
        if (_watts == null || !isConnected(now)) {
            return null;
        }
        return now - _lastEventAt < EVENT_TIMEOUT_MS ? _watts : 0;
    }

    function cadence(now) {
        if (_rpm == null || !isConnected(now)) {
            return null;
        }
        return now - _lastEventAt < EVENT_TIMEOUT_MS ? _rpm : 0;
    }

    private function clearReading() {
        // Keep the packet timestamp across ANT search events so the ride can time the outage.
        _lastEventAt = null;
        _eventCount = null;
        _watts = null;
        _rpm = null;
    }
}
