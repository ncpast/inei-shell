pragma Singleton
import QtQuick

Item {
    function clamp(val, min, max) {
        return Math.max(min, Math.min(max, val))
    }

    function toggle(model, index, currentValue, prop) {
        model.setProperty(index, prop, !currentValue)
    }
}
