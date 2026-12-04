import QtQuick

// Renders one of the MochiArt SVG strings, crisp at any size.
Image {
    id: root
    property string svg: ""
    source: svg.length ? MochiArt.uri(svg) : ""
    sourceSize.width: Math.ceil(width * 2)
    sourceSize.height: Math.ceil(height * 2)
    fillMode: Image.PreserveAspectFit
    smooth: true
    mipmap: true
    asynchronous: false
    cache: true
}
