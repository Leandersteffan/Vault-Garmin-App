// Simple global handoff between picker delegates and views.
// Avoids relying on Application.getApp() dispatch/casting quirks.

module NavQueue {

    var _pending; // {:kind=>String, :payload=>Object} or null

    function setPending(kind, payload) {
        _pending = { :kind => kind, :payload => payload };
    }

    function consumePending() {
        var p = _pending;
        _pending = null;
        return p;
    }
}

