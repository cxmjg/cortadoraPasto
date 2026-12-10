// Bracket para los motores amarillos, sin reimprimir el chasis.
//
// En el chasis los dos agujeros están en el plano de la placa, a 17,6 mm.
// El motor, atornillado ahí, deja el eje vertical. En este motor los agujeros
// van uno arriba del otro y el eje es paralelo a esos tornillos: para que el
// eje salga horizontal, la pared del bracket tiene que quedar vertical.
//
// Los agujeros del motor quedan por debajo de la aleta, separados de los
// tornillos del chasis. La pared es más alta para darles lugar.
//
// Se imprime dos veces la misma pieza. La cara plana apoya en la cama y las
// cajeras de las tuercas quedan hacia arriba. En el robot, esa cara plana va
// contra la cara de abajo del chasis, la pared hacia afuera y el cilindro
// del motor hacia atrás.
//
// Tornillos:
//   Chasis: M3 x 16 avellanado, tuerca en la cajera. Cuatro en total.
//   Motor:  el tornillo atraviesa la caja y la pared. Tuerca del lado de adentro.
//           M3 x 35 si la caja mide cerca de 19 mm a lo largo del eje,
//           M3 x 40 si mide cerca de 22 mm.
use <chasis.scad>

/* [Motor] */
// Alto de la caja con el eje horizontal. Sirve para saber si roza la placa.
alto_caja = 22.5;
// Distancia entre centros de los dos agujeros. Es la del chasis.
separacion_agujeros = 17.6;
// Del centro de los agujeros al eje, hacia la cuchilla.
distancia_eje_a_agujeros = 20;
// Ancho de la caja a lo largo del eje. Solo ubica la rueda.
espesor_caja = 18.8;
// Copias de chasis.scad. `use` no trae variables, solo funciones.
espesor_placa_bracket = 6;
altura_eje_rueda_loca = 9.2;

/* [Pieza] */
espesor_aleta = 5;
espesor_pared = 10;
ancho_pared = 16;
radio_redondeo = 1.2;
diametro_paso_chasis = 3.4;
diametro_paso_motor = 3.3;
// Tuerca M3: 5,5 entre caras, 2,4 de espesor.
lado_tuerca = 6.0;
boca_tuerca = 5.6;
profundidad_tuerca = 2.7;
espesor_nervio = 2.6;
// Aire entre el borde del agujero de arriba y la cara superior de la aleta.
despeje_agujero_motor = 4;

function z_superior() = espesor_aleta + diametro_paso_motor / 2 + despeje_agujero_motor;
function z_eje() = z_superior() + separacion_agujeros / 2;
function z_inferior() = z_superior() + separacion_agujeros;
function y_agujero_ext() = espesor_pared + lado_tuerca / 2 + 0.8;
function y_agujero_int() = y_agujero_ext() + separacion_agujeros;
function z_fondo() = z_inferior() + diametro_paso_motor / 2 * sqrt(2) + radio_redondeo + 2;

module perfil_rebaje() {
    difference() {
        square([radio_redondeo, radio_redondeo]);
        translate([radio_redondeo, radio_redondeo])
            circle(r = radio_redondeo, $fn = 24);
    }
}

// Cilindro con el labio de arriba redondo. La base, la que apoya en el
// chasis, queda viva.
module cilindro_aleta(radio) {
    cylinder(h = espesor_aleta - radio_redondeo, r = radio, $fn = 48);
    translate([0, 0, espesor_aleta - radio_redondeo])
        rotate_extrude($fn = 48)
            translate([radio - radio_redondeo, 0])
                perfil_rebaje();
}

// Perfil de la pared: base viva, esquinas de arriba redondas.
module perfil_pared() {
    hull() {
        translate([-ancho_pared / 2, 0])
            square([ancho_pared, 0.02]);
        translate([-ancho_pared / 2 + radio_redondeo, z_fondo() - radio_redondeo])
            circle(r = radio_redondeo, $fn = 24);
        translate([ancho_pared / 2 - radio_redondeo, z_fondo() - radio_redondeo])
            circle(r = radio_redondeo, $fn = 24);
    }
}

module pared() {
    // La cara y = 0 es la del motor: rectángulo vivo.
    // La cara z = 0 apoya en el chasis: también viva.
    hull() {
        translate([-ancho_pared / 2, 0, 0])
            cube([ancho_pared, 0.02, z_fondo()]);
        translate([0, espesor_pared, 0])
            rotate([90, 0, 0])
                linear_extrude(height = 0.02)
                    perfil_pared();
    }
}

module solido() {
    radio = ancho_pared / 2;
    hull() {
        translate([0, y_agujero_ext(), 0]) cilindro_aleta(radio);
        translate([0, y_agujero_int(), 0]) cilindro_aleta(radio);
    }
    hull() {
        translate([0, y_agujero_ext(), 0]) cilindro_aleta(radio);
        translate([-ancho_pared / 2, 0, 0])
            cube([ancho_pared, espesor_pared, espesor_aleta]);
    }
    // El rebaje del lado de la pared, sobre el tramo recto de la aleta.
    translate([radio - radio_redondeo, y_agujero_int(), espesor_aleta - radio_redondeo])
        rotate([90, 0, 0])
            linear_extrude(height = y_agujero_int() - y_agujero_ext())
                perfil_rebaje();
    translate([-radio + radio_redondeo, y_agujero_int(), espesor_aleta - radio_redondeo])
        rotate([90, 0, 0])
            linear_extrude(height = y_agujero_int() - y_agujero_ext())
                mirror([1, 0, 0])
                    perfil_rebaje();
    pared();
    // Filete en la esquina interior, lejos de la cara del motor y de la del chasis.
    translate([radio - radio_redondeo, espesor_pared, espesor_aleta])
        rotate([0, -90, 0])
            linear_extrude(height = ancho_pared - 2 * radio_redondeo)
                intersection() {
                    square([radio_redondeo, radio_redondeo]);
                    circle(r = radio_redondeo, $fn = 24);
                }
    // Nervios en el borde de la cara plana, por dentro del redondeo.
    for (lado = [-1, 1])
        translate([
            lado * (radio - radio_redondeo) - (lado > 0 ? espesor_nervio : 0),
            espesor_pared,
            espesor_aleta
        ])
            nervio(y_agujero_int() - espesor_pared - lado_tuerca);
}

module nervio(largo) {
    radio = min(radio_redondeo, espesor_nervio / 2 - 0.2);
    alto = 8;
    // y = 0 apoya entero en la pared del motor. z = 0 apoya entero en la aleta.
    // El redondeo queda en el extremo libre, del lado opuesto a esas caras.
    hull() {
        cube([espesor_nervio, 0.04, alto]);
        translate([radio, largo - radio, 0])
            cylinder(h = alto - radio, r = radio, $fn = 20);
        translate([espesor_nervio - radio, largo - radio, 0])
            cylinder(h = alto - radio, r = radio, $fn = 20);
        translate([radio, largo - radio, alto - radio])
            sphere(r = radio, $fn = 20);
        translate([espesor_nervio - radio, largo - radio, alto - radio])
            sphere(r = radio, $fn = 20);
    }
}

// Gota con la punta hacia +Z, extruida en Y. El círculo queda entero
// salvo el techo, que cierra en punta para imprimir sin soporte.
module gota_en_y(largo, diametro) {
    radio = diametro / 2;
    // La extrusión, luego de rotar, corre hacia -Y. Se la corre para que
    // entre por la cara del motor y salga por la cara interior.
    translate([0, largo - 0.6, 0])
        rotate([90, 0, 0])
            linear_extrude(height = largo)
                polygon(concat(
                    [for (angulo = [135:12:405]) [radio * cos(angulo), radio * sin(angulo)]],
                    [[0, radio * sqrt(2)]]
                ));
}

module cajera_chasis() {
    translate([-lado_tuerca / 2, -lado_tuerca / 2, espesor_aleta - profundidad_tuerca])
        cube([lado_tuerca, lado_tuerca, profundidad_tuerca]);
    translate([-boca_tuerca / 2, -boca_tuerca / 2, espesor_aleta - 0.8])
        cube([boca_tuerca, boca_tuerca, 1.2]);
}

module cortes() {
    for (y = [y_agujero_ext(), y_agujero_int()]) {
        translate([0, y, -0.2])
            cylinder(h = espesor_aleta + 0.4, d = diametro_paso_chasis, $fn = 24);
        translate([0, y, 0])
            cajera_chasis();
    }
    for (z = [z_superior(), z_inferior()])
        translate([0, 0, z])
            gota_en_y(espesor_pared + 1.2, diametro_paso_motor);
}

module bracket() {
    difference() {
        solido();
        cortes();
    }
}

// lado +1 es el costado +Y del chasis. La pared queda hacia afuera.
module bracket_lado_positivo() {
    translate([
        x_agujeros_tt(),
        y_via() + separacion_agujeros / 2,
        -espesor_placa_bracket
    ])
        rotate([180, 0, 0])
            translate([0, -y_agujero_ext(), 0])
                bracket();
}

module bracket_puesto(lado) {
    if (lado > 0)
        bracket_lado_positivo();
    else
        mirror([0, 1, 0])
            bracket_lado_positivo();
}

module verificar_bracket() {
    assert(separacion_agujeros == 17.6, "La separación no coincide con el chasis.");
    assert(z_superior() - diametro_paso_motor / 2 > espesor_aleta + 2,
        "El agujero del motor sigue encima de la aleta.");
    assert(y_agujero_ext() > espesor_pared + lado_tuerca / 2,
        "La tuerca del chasis choca con la pared.");
    assert(z_fondo() > z_inferior() + diametro_paso_motor / 2 * sqrt(2) + 1,
        "La punta del agujero de abajo se sale de la pared.");
    assert(ancho_pared / 2 - radio_redondeo - espesor_nervio > lado_tuerca / 2,
        "El nervio tapa la tuerca del chasis.");
}

function mm(valor) = round(valor * 100) / 100;

echo(str(
    "Eje del motor a ", mm(z_eje()),
    " mm bajo la placa. Las ruedas locas están a ", mm(altura_eje_rueda_loca),
    " mm: el eje motriz queda ", mm(z_eje() - altura_eje_rueda_loca), " mm más bajo"
));
echo(str(
    "Techo de la caja a ", mm(z_eje() - alto_caja / 2),
    " mm de la placa. Agujero de arriba a ", mm(z_superior()), " mm de la cara del chasis"
));
echo(str(
    "El eje sale en x = ", mm(x_agujeros_tt() + distancia_eje_a_agujeros),
    " mm, y a ", mm(y_via() + separacion_agujeros / 2 + y_agujero_ext() + espesor_caja / 2),
    " mm del centro"
));
echo("Chasis: M3 x 16 avellanado y tuerca. Motor: M3 x 35 o M3 x 40, pasante, tuerca del lado de adentro");

verificar_bracket();

bracket();
translate([ancho_pared + 12, 0, 0])
    bracket();
