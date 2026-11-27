class RollingAverage {
    private var _samples;
    private var _index = 0;
    private var _count = 0;
    private var _sum = 0;

    function initialize(size) {
        _samples = new [size];
    }

    function sample(value) {
        var size = _samples.size();
        if (value == null) {
            if (_count > 0) {
                _samples = new [size];
                _index = 0;
                _count = 0;
                _sum = 0;
            }
            return;
        }

        var previous = _samples[_index];
        if (previous == null) {
            _count += 1;
        } else {
            _sum -= previous;
        }
        _samples[_index] = value;
        _sum += value;
        _index = (_index + 1) % size;
    }

    function value() {
        return _count == 0 ? null : (_sum + _count / 2) / _count;
    }
}
