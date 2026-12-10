// Vista de conjunto. No se exporta como una sola pieza.
// corte = true muestra el interior.
// explotar de 0 a 1 separa las piezas.
//
// Orden de armado:
// 1. Tornillo M3 x 18 avellanado por el aro, el planeta y el disco. La cabeza mira al motor.
// 2. Ese conjunto entra por la boca delantera del cuerpo, engranando con la corona.
// 3. Tapa y base con 6 tornillos M3. El faldón centra cada tapa.
// 4. Motor contra la base: el piñón entra al centro y se atornilla con 2 M3.
// 5. La pieza de 25 mm en el tornillo de salida, tuerca, y un pasador de 2 mm en el agujero.
include <piezas.scad>

corte = false;
explotar = 0;
mostrar_pinon = true;
mostrar_pieza_usuario = true;

module grupo_giratorio() {
    color("Goldenrod")
        for (indice = [0:cantidad_planetas - 1]) {
            angulo = angulo_planeta(indice);
            rotate([0, 0, angulo])
                translate([distancia_ejes(), 0, z_inicio_engrane()])
                    rotate([0, 0, giro_planeta(angulo)])
                        engranaje_planeta();
        }
    color("Silver")
        for (indice = [0:cantidad_planetas - 1])
            rotate([0, 0, angulo_planeta(indice)])
                translate([distancia_ejes(), 0, z_cabeza_tornillo_planeta()])
                    tornillo_planeta();
    color("Coral")
        translate([0, 0, z_inicio_aro()])
            aro_pasadores();
    color("SeaGreen")
        translate([0, 0, z_inicio_disco()])
            portaplanetas();
}

module ensamble() {
    separacion = explotar * 24;

    color("DimGray")
        translate([0, 0, -separacion])
            base_motor();

    if (mostrar_pinon)
        color("Crimson")
            translate([0, 0, -separacion])
                pinon_motor();

    color("SteelBlue")
        translate([0, 0, espesor_base])
            cuerpo();

    translate([0, 0, separacion * 0.35])
        grupo_giratorio();

    color("SlateGray")
        translate([0, 0, z_cara_interna_tapa() + separacion * 1.6])
            tapa();

    if (mostrar_pieza_usuario)
        color([0.25, 0.55, 0.85, 0.4])
            translate([0, 0, z_fin_hombro() + separacion * 2.3])
                pieza_usuario();

    color("Khaki")
        translate([0, 0, z_fin_hombro() + espesor_pieza_montada + separacion * 2.6])
            arandela();

    color("DarkOrange")
        translate([0, 0, z_fin_hombro() + espesor_pieza_giratoria + separacion * 2.9])
            tuerca();
}

if (corte)
    difference() {
        ensamble();
        // Corta por el plano que pasa por un planeta (está sobre el eje Y).
        translate([0, -250, -40])
            cube([250, 500, 520]);
    }
else
    ensamble();
