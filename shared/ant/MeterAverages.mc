class MeterAverages {
    private var _powerSum = 0L;
    private var _powerCount = 0;
    private var _cadenceSum = 0L;
    private var _cadenceCount = 0;

    function sample(watts, rpm) {
        // Power includes coasting. Cadence measures pedalling.
        if (watts != null) {
            _powerSum += watts;
            _powerCount += 1;
        }
        if (rpm != null && rpm > 0) {
            _cadenceSum += rpm;
            _cadenceCount += 1;
        }
    }

    function power() {
        return roundedAverage(_powerSum, _powerCount);
    }

    function cadence() {
        return roundedAverage(_cadenceSum, _cadenceCount);
    }

    private function roundedAverage(sum, count) {
        return count == 0 ? null : ((sum + count / 2) / count).toNumber();
    }
}
