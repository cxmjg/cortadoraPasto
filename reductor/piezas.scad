// Sólidos del reductor. Cada archivo de pieza incluye este y deja una sola sobre la cama.
include <parametros.scad>
include <engranajes.scad>
use <threads.scad>

module repetir_planetas() {
    for (indice = [0:cantidad_planetas - 1])
        rotate([0, 0, angulo_planeta(indice)])
            children();
}

module agujeros_carcasa(z0, profundidad) {
    for (indice = [0:cantidad_tornillos_tapa - 1])
        rotate([0, 0, angulo_tornillo_tapa(indice)])
            translate([radio_tornillos_tapa(), 0, z0])
                cylinder(h = profundidad, d = diametro_tornillo_tapa, $fn = 22);
}

module filete_eje(radio_eje, radio_filete) {
    if (radio_filete > 0)
        rotate_extrude(convexity = 4, $fn = 64)
            translate([radio_eje, 0])
                difference() {
                    square([radio_filete + 0.02, radio_filete + 0.02]);
                    translate([radio_filete, radio_filete])
                        circle(r = radio_filete, $fn = 20);
                }
}

module cilindro_con_planos(alto, diametro, ancho) {
    intersection() {
        cylinder(h = alto, d = diametro, $fn = 80);
        translate([-ancho / 2, -diametro, -0.05])
            cube([ancho, diametro * 2, alto + 0.1]);
    }
}

// Cierra el plano de la llave hacia el diámetro completo con el mismo ángulo
// que la rosca, para que el borde de arriba no quede en el aire.
module rampa_planos(alto, diametro, ancho) {
    intersection() {
        cylinder(h = alto, d = diametro, $fn = 80);
        hull() {
            translate([-ancho / 2, -diametro, -0.02])
                cube([ancho, diametro * 2, 0.04]);
            translate([-diametro / 2, -diametro, alto])
                cube([diametro, diametro * 2, 0.04]);
        }
    }
}

module saliente_hombro() {
    tierra = 1.6;
    vuelo = diametro_hombro / 2 - ancho_llave_hombro / 2;
    rampa = vuelo * tan(angulo_flanco_rosca);
    zona_llave = saliente_hombro - tierra - rampa;
    assert(zona_llave >= 4, "La rampa de la llave se come la zona plana. Subí saliente_hombro.");
    cylinder(h = tierra, d = diametro_hombro, $fn = 80);
    translate([0, 0, tierra])
        cilindro_con_planos(zona_llave + 0.02, diametro_hombro, ancho_llave_hombro);
    translate([0, 0, tierra + zona_llave])
        rampa_planos(rampa, diametro_hombro, ancho_llave_hombro);
}

// Rosca de flanco abierto para imprimirla parada, sin soportes.
// La librería lee screw_resolution del llamador.
module rosca_externa(alto) {
    screw_resolution = $preview ? 0.85 : 0.3;
    if (sentido_rosca < 0)
        mirror([1, 0, 0])
            ScrewThread(diametro_nominal_rosca(), alto, paso_rosca, angulo_flanco_rosca, tolerance = holgura_rosca);
    else
        ScrewThread(diametro_nominal_rosca(), alto, paso_rosca, angulo_flanco_rosca, tolerance = holgura_rosca);
}

module vastago() {
    diametro = diametro_vastago();
    liso = espesor_pieza_giratoria;
    rosca = largo_rosca();
    piloto = diametro_fondo_rosca() - 0.6;
    cylinder(h = liso, d = diametro, $fn = 80);
    translate([0, 0, liso])
        rosca_externa(rosca);
    translate([0, 0, liso + rosca - 0.02]) {
        cuerpo = max(largo_piloto - 0.75, 0.2) + 0.02;
        cylinder(h = cuerpo, d = piloto, $fn = 48);
        translate([0, 0, cuerpo])
            cylinder(h = 0.75, d1 = piloto, d2 = max(piloto - 1.8, 1), $fn = 48);
    }
}

module faldon_hacia_arriba(z_base) {
    translate([0, 0, z_base])
        difference() {
            cylinder(h = altura_faldon, d = diametro_faldon_exterior(), $fn = 160);
            translate([0, 0, -0.04])
                cylinder(h = altura_faldon + 0.08, d = diametro_faldon_interior(), $fn = 160);
            translate([0, 0, altura_faldon - 0.7])
                cylinder(
                    h = 0.76,
                    d1 = diametro_faldon_interior(),
                    d2 = diametro_faldon_interior() + 1.8,
                    $fn = 120
                );
        }
}

// --- Piezas para imprimir ---------------------------------------------------

module engranaje_planeta() {
    engranaje_externo(
        dientes_planeta,
        altura_engrane_util(),
        diametro_agujero_planeta(),
        holgura_diente
    );
}

// Tornillo M3 x 18 avellanado. z = 0 es la cara de la cabeza. No se imprime.
module tornillo_planeta() {
    cylinder(
        h = altura_cabeza_tornillo_planeta,
        d1 = diametro_cabeza_tornillo_planeta,
        d2 = diametro_tornillo_planeta,
        $fn = 24
    );
    cylinder(h = largo_tornillo_planeta, d = diametro_tornillo_planeta, $fn = 18);
}

module aro_pasadores() {
    difference() {
        cylinder(h = espesor_aro, d = 2 * radio_aro_exterior(), $fn = 80);
        translate([0, 0, -0.1])
            cylinder(h = espesor_aro + 0.2, d = 2 * radio_aro_interior(), $fn = 48);
        repetir_planetas() {
            translate([distancia_ejes(), 0, -0.1])
                cylinder(h = espesor_aro + 0.2, d = diametro_paso_aro, $fn = 24);
            translate([distancia_ejes(), 0, -0.01])
                cylinder(
                    h = altura_cabeza_tornillo_planeta + 0.01,
                    d1 = diametro_cabeza_tornillo_planeta,
                    d2 = diametro_paso_aro,
                    $fn = 28
                );
        }
    }
}

// Disco del lado de los planetas en z = 0. El tornillo de salida crece hacia +z.
module portaplanetas() {
    z_cojinete = espesor_disco;
    largo_cojinete = juego_axial_disco + espesor_tapa;
    z_saliente = z_cojinete + largo_cojinete;
    z_vastago = z_saliente + saliente_hombro;

    difference() {
        union() {
            cylinder(h = espesor_disco, d = diametro_disco(), $fn = 120);
            translate([0, 0, espesor_disco])
                filete_eje(diametro_hombro / 2, filete_eje);
            translate([0, 0, z_cojinete])
                cylinder(h = largo_cojinete, d = diametro_hombro, $fn = 100);
            translate([0, 0, z_saliente])
                saliente_hombro();
            translate([0, 0, z_vastago])
                vastago();
        }
        repetir_planetas()
            translate([distancia_ejes(), 0, -0.05])
                cylinder(
                    h = profundidad_tornillo_en_disco() + 0.05,
                    d = diametro_rosca_disco,
                    $fn = 20
                );
        if (agujero_traba)
            translate([0, 0, z_vastago + z_traba()])
                rotate([90, 0, 0])
                    cylinder(h = diametro_vastago() + 4, d = diametro_traba, center = true, $fn = 16);
    }
}

// z = 0 es la cara que apoya en la base. z = altura_cuerpo es la boca de la tapa.
module cuerpo() {
    difference() {
        cylinder(h = altura_cuerpo(), d = diametro_exterior_cuerpo(), $fn = 160);
        translate([0, 0, -0.15])
            cylinder(h = z_inicio_engrane() - espesor_base + 0.2, d = diametro_camara_trasera(), $fn = 100);
        translate([0, 0, -0.02])
            cylinder(h = 0.7, d1 = diametro_camara_trasera() + 1.6, d2 = diametro_camara_trasera(), $fn = 100);
        translate([0, 0, z_inicio_engrane() - espesor_base])
            hueco_corona(altura_engrane_util() + 0.08, holgura_diente);
        translate([0, 0, z_fin_engrane() - espesor_base - 0.04])
            cylinder(h = holgura_axial + 0.08, d = diametro_camara_trasera(), $fn = 100);
        translate([0, 0, z_inicio_disco() - espesor_base - 0.04])
            cylinder(
                h = altura_cuerpo() - (z_inicio_disco() - espesor_base) + 0.2,
                d = diametro_alojamiento_disco(),
                $fn = 120
            );
        translate([0, 0, altura_cuerpo() - 0.7])
            cylinder(
                h = 0.76,
                d1 = diametro_alojamiento_disco(),
                d2 = diametro_alojamiento_disco() + 1.4,
                $fn = 100
            );
        agujeros_carcasa(-0.1, altura_cuerpo() + 0.2);
    }
}

// Cara del motor en z = 0. El faldón sube y abraza al cuerpo.
// El manguito central alarga el hueco hasta el engranaje del motor.
module base_motor() {
    difference() {
        union() {
            cylinder(h = espesor_base, d = diametro_faldon_exterior(), $fn = 160);
            faldon_hacia_arriba(espesor_base);
            cylinder(h = distancia_engranaje_motor, d = diametro_manguito_motor(), $fn = 80);
        }
        translate([0, 0, -0.1])
            cylinder(h = distancia_engranaje_motor + 0.2, d = diametro_hueco_motor, $fn = 64);
        translate([0, 0, -0.01])
            cylinder(
                h = 0.45,
                d1 = diametro_hueco_motor + 1.2,
                d2 = diametro_hueco_motor,
                $fn = 48
            );
        for (lado = [-1, 1])
            translate([lado * separacion_agujeros_motor / 2, 0, 0]) {
                translate([0, 0, -0.1])
                    cylinder(
                        h = espesor_base - profundidad_cajera_tuerca_motor + 0.1,
                        d = diametro_paso_tornillo_motor,
                        $fn = 24
                    );
                translate([0, 0, espesor_base - profundidad_cajera_tuerca_motor])
                    rotate([0, 0, 30])
                        cylinder(
                            h = profundidad_cajera_tuerca_motor + 0.12,
                            d = (entre_caras_tuerca_m3 + holgura_tuerca_m3) / cos(30),
                            $fn = 6
                        );
            }
        agujeros_carcasa(-0.1, espesor_base + 0.2);
    }
}

// Cara interna (contra el cuerpo) en z = 0. El faldón va hacia -z.
// El archivo tapa.scad la da vuelta para imprimirla con el faldón arriba.
module tapa() {
    difference() {
        union() {
            cylinder(h = espesor_tapa, d = diametro_faldon_exterior(), $fn = 160);
            translate([0, 0, -altura_faldon])
                difference() {
                    cylinder(h = altura_faldon, d = diametro_faldon_exterior(), $fn = 160);
                    translate([0, 0, -0.04])
                        cylinder(h = altura_faldon + 0.04, d = diametro_faldon_interior(), $fn = 160);
                    translate([0, 0, -0.02])
                        cylinder(
                            h = 0.75,
                            d1 = diametro_faldon_interior() + 1.8,
                            d2 = diametro_faldon_interior(),
                            $fn = 120
                        );
                }
        }
        translate([0, 0, -0.15])
            cylinder(h = espesor_tapa + 0.3, d = diametro_cojinete(), $fn = 90);
        translate([0, 0, -0.01])
            cylinder(h = 0.7, d1 = diametro_cojinete() + 1.6, d2 = diametro_cojinete(), $fn = 72);
        agujeros_carcasa(-0.1, espesor_tapa + 0.2);
        for (indice = [0:cantidad_tornillos_tapa - 1])
            rotate([0, 0, angulo_tornillo_tapa(indice)])
                translate([radio_tornillos_tapa(), 0, espesor_tapa - profundidad_asiento_tornillo])
                    cylinder(
                        h = profundidad_asiento_tornillo + 0.1,
                        d = diametro_asiento_tornillo,
                        $fn = 24
                    );
    }
}

module cuerpo_tuerca(diametro, menor) {
    difference() {
        cylinder(h = espesor_tuerca, d = ancho_tuerca / cos(30), $fn = 6);
        translate([0, 0, -0.01])
            cylinder(h = 1.15, d1 = diametro + 2.8, d2 = menor + 0.4, $fn = 64);
        translate([0, 0, espesor_tuerca - 1.14])
            cylinder(h = 1.15, d1 = menor + 0.4, d2 = diametro + 2.8, $fn = 64);
    }
}

module tuerca_roscada(menor) {
    screw_resolution = $preview ? 0.85 : 0.3;
    ScrewHole(
        diametro_nominal_rosca(),
        espesor_tuerca + 0.4,
        position = [0, 0, -0.2],
        pitch = paso_rosca,
        tooth_angle = angulo_flanco_rosca,
        tolerance = holgura_rosca
    )
        cuerpo_tuerca(diametro_vastago(), menor);
}

module tuerca() {
    menor = diametro_menor_tuerca();
    if (sentido_rosca < 0)
        mirror([1, 0, 0])
            tuerca_roscada(menor);
    else
        tuerca_roscada(menor);
}

// Piñón para el eje del motor. z = 0 apoya en la carcasa; los dientes empiezan después del cubo.
module pinon_motor() {
    alto_diente = altura_pinon - distancia_engranaje_motor;
    agujero = diametro_eje_motor + holgura_eje_motor;
    difference() {
        union() {
            cylinder(h = distancia_engranaje_motor, d = diametro_cubo_pinon, $fn = 64);
            translate([0, 0, distancia_engranaje_motor])
                perfil_externo(dientes_sol, alto_diente, 0, $preview ? 5 : 10);
        }
        translate([0, 0, -0.2])
            cylinder(h = altura_pinon + 0.4, d = agujero, $fn = 36);
        translate([0, 0, -0.01])
            cylinder(h = 0.7, d1 = agujero + 1.4, d2 = agujero, $fn = 36);
        translate([0, 0, distancia_engranaje_motor / 2])
            agujero_prisionero();
    }
}

// Agujero horizontal con techo en punta, para imprimir el cubo parado y sin soporte.
module agujero_prisionero() {
    radio = diametro_prisionero_pinon / 2;
    rotate([0, 90, 0])
        linear_extrude(height = diametro_cubo_pinon + 2, center = true)
            polygon(concat(
                [for (angulo = [135:-10:-135]) [radio * cos(angulo), radio * sin(angulo)]],
                [[-radio * sqrt(2), 0]]
            ));
}

// Calibre del piñón del motor. Sirve para comparar dientes, no forma parte del reductor.
module referencia_pinon() {
    engranaje_externo(dientes_sol, altura_pinon - distancia_engranaje_motor, 0, 0);
}

// Disco transparente del ensamble: representa la pieza que ya tenés.
module pieza_usuario() {
    difference() {
        cylinder(h = espesor_pieza_montada, d = diametro_visual_pieza, $fn = 80);
        translate([0, 0, -0.1])
            cylinder(h = espesor_pieza_montada + 0.2, d = diametro_hueco_pieza, $fn = 64);
    }
}

// Llena el tramo liso que la cuchilla no ocupa, para que la tuerca pueda apretar.
module arandela() {
    agujero = diametro_agujero_arandela();
    // En una arandela de 1 mm el chaflán de 0.5 se come la cara plana.
    entrada = min(0.5, espesor_arandela() * 0.25);
    difference() {
        cylinder(h = espesor_arandela(), d = diametro_arandela(), $fn = 80);
        translate([0, 0, -0.1])
            cylinder(h = espesor_arandela() + 0.2, d = agujero, $fn = 64);
        translate([0, 0, -0.01])
            cylinder(h = entrada + 0.01, d1 = agujero + entrada * 2.4, d2 = agujero, $fn = 48);
        translate([0, 0, espesor_arandela() - entrada])
            cylinder(h = entrada + 0.01, d1 = agujero, d2 = agujero + entrada * 2.4, $fn = 48);
    }
}
