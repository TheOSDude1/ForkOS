// Icone a tratto della modalità modifica (le stesse dell'anteprima).
import QtQuick

Image {
    id: g
    property string kind: "grid"
    property color color: "white"
    property real size: 20
    readonly property var paths: ({
        clock: "M10 3a7 7 0 1 0 0 14 7 7 0 0 0 0-14M10 6v4l3 2",
        sun: "M10 6.5a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7M10 2v1.5M10 16.5V18M2 10h1.5M16.5 10H18M4.3 4.3l1.1 1.1M14.6 14.6l1.1 1.1M4.3 15.7l1.1-1.1M14.6 5.4l1.1-1.1",
        cal: "M4 5h12v11H4zM4 8.5h12M7 3v3M13 3v3",
        cpu: "M6 6h8v8H6zM8 3v3M12 3v3M8 14v3M12 14v3M3 8h3M3 12h3M14 8h3M14 12h3",
        list: "M8 5.5h9M8 10h9M8 14.5h9M3.5 5.5h.5M3.5 10h.5M3.5 14.5h.5",
        note: "M8 15V4.5l8-1.5v10M8 15a2 2 0 1 1-4 0 2 2 0 0 1 4 0M16 13a2 2 0 1 1-4 0 2 2 0 0 1 4 0",
        batt: "M3 7h12v6H3zM17 9v2M5 9v2M7.5 9v2",
        disk: "M3 11.5h14V16H3zM3 11.5L5.5 5h9l2.5 6.5M13.5 13.8h.5",
        bell: "M10 3a4.5 4.5 0 0 0-4.5 4.5V11L4 13.5h12L14.5 11V7.5A4.5 4.5 0 0 0 10 3M8.5 16h3",
        wifi: "M3 8a10 10 0 0 1 14 0M5.5 11a6.5 6.5 0 0 1 9 0M8 13.8a3 3 0 0 1 4 0M10 16.2v.1",
        ctl: "M3 6.5h8M15 6.5h2M3 13.5h2M9 13.5h8M13 4.5a2 2 0 1 0 0 4 2 2 0 0 0 0-4M7 11.5a2 2 0 1 0 0 4 2 2 0 0 0 0-4",
        up: "M5.5 12l4.5-4.5 4.5 4.5",
        usb: "M7 8V3h6v5M5.5 8h9v6l-2 3h-5l-2-3z",
        island: "M3.5 3.5h5v5h-5zM11.5 3.5h5v5h-5zM3.5 11.5h5v5h-5zM11.5 11.5h5v5h-5z",
        check: "M4.5 10.5l3.5 3.5 7.5-8",
        trash: "M3.5 5.5h13M8 5.5V4a1 1 0 0 1 1-1h2a1 1 0 0 1 1 1v1.5M5.2 5.5l.7 9.6a1.5 1.5 0 0 0 1.5 1.4h5.2a1.5 1.5 0 0 0 1.5-1.4l.7-9.6",
        grid: "M3.5 3.5h5v5h-5zM11.5 3.5h5v5h-5zM3.5 11.5h5v5h-5zM11.5 11.5h5v5h-5z"
    })
    width: size; height: size
    sourceSize: Qt.size(size * 2, size * 2)
    function hex(v) { var h = Math.round(v * 255).toString(16); return h.length < 2 ? "0" + h : h; }
    source: "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20" fill="none" stroke="#'
        + hex(color.r) + hex(color.g) + hex(color.b) + '" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="' + (paths[kind] || paths.grid) + '"/></svg>')
}
