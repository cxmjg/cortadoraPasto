// Carcasa con la corona, quieta. Imprimir 1, boca delantera sobre la cama.
// Medidas en parametros.scad. Render (F6) y exportar STL.
include <piezas.scad>

rotate([0, 180, 0])
    translate([0, 0, -altura_cuerpo()])
        cuerpo();
