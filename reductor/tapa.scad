// Tapa delantera, con el cojinete del eje. Imprimir 1.
// Queda con la cara exterior sobre la cama y el faldón hacia arriba.
// Medidas en parametros.scad. Render (F6) y exportar STL.
include <piezas.scad>

translate([0, 0, espesor_tapa])
    rotate([180, 0, 0])
        tapa();
