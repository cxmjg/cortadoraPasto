// Chasis de la cortadora.
// La cara z = 0 es la de arriba. Ahí apoyan el reductor, la electrónica y las baterías.
// Por debajo cuelgan la cuchilla, los dos motores amarillos y las dos ruedas locas.
// Adelante es +X. Atrás es -X. Los motores van atrás y las ruedas locas adelante.
//
// Imprimir boca abajo: la cara superior sobre la cama y las orejas hacia arriba.
// El archivo ya sale en esa orientación.
include <../reductor/parametros.scad>

/* [Placa] */
// El cuerpo es una X: núcleo en el centro y un brazo a cada rueda.
largo_chasis = 208;
ancho_chasis = 180;
espesor_placa = 6;
ancho_brazo = 24;
margen_nucleo = 4;

/* [Cuchilla y reductor] */
diametro_cuchilla = 130;
holgura_hombro_chasis = 1.2;
diametro_cabeza_avellanada = 6.6;
altura_cabeza_avellanada = 1.8;

/* [Motores amarillos TT] */
// El cilindro del motor queda a 90° del eje de la rueda.
// Eje de la rueda: Y, hacia afuera. Cilindro: X, hacia atrás, y sobresale de la placa.
// La cara grande de la caja apoya en el chasis. Dos M3 la atraviesan en vertical.
largo_caja_tt = 37;
largo_cilindro_tt = 33;
ancho_caja_tt = 22.5;
alto_caja_tt = 18.5;
separacion_agujeros_tt = 17.6;
// Desde el extremo de la caja que toca el cilindro.
distancia_agujero_al_cilindro = 5;
// El eje de la rueda está cerca del extremo opuesto al cilindro.
distancia_eje_al_extremo = 12;
diametro_paso_tt = 3.3;
altura_eje_tt = 9.2;
diametro_rueda = 65;
espesor_oreja_rueda = 7;

/* [Ruedas locas] */
diametro_eje_acero = 4;
holgura_eje_acero = 0.3;
ancho_rueda_loca = 24;
holgura_rueda_loca = 1.2;

/* [Gabinete] */
// Cuatro avellanados M3, adelante del reductor. El gabinete se modela después.
centro_gabinete_x = 66;
separacion_gabinete_x = 32;
separacion_gabinete_y = 40;

function y_via() = ancho_chasis / 2 - 23;
function x_eje_motor() = -largo_chasis / 2 + 26;
function x_rueda() = largo_chasis / 2 - 26;
// El extremo opuesto al cilindro mira hacia la cuchilla. El cilindro sale hacia atrás.
function x_extremo_eje() = x_eje_motor() + distancia_eje_al_extremo;
function x_extremo_cilindro() = x_eje_motor() - (largo_caja_tt - distancia_eje_al_extremo);
function x_agujeros_tt() = x_extremo_cilindro() + distancia_agujero_al_cilindro;

function luz_rueda() = ancho_rueda_loca + holgura_rueda_loca;
function centro_oreja(luz, espesor) = luz / 2 + espesor / 2;

function diametro_agujero_eje() = diametro_eje_acero + holgura_eje_acero;
function z_eje() = -espesor_placa - altura_eje_tt;

// La cuchilla apoya en el extremo del hombro, que atraviesa la placa.
function despegue_cuchilla() = saliente_hombro - espesor_placa;
function claro_suelo_cuchilla() =
    diametro_rueda / 2 - altura_eje_tt - despegue_cuchilla() - espesor_pieza_montada;

// La rueda es un disco. A la altura de la cuchilla llega menos que su radio.
function alcance_rueda_a_la_cuchilla() =
    let (
        baja = diametro_rueda / 2 - claro_suelo_cuchilla() - espesor_pieza_montada / 2,
        radio = diametro_rueda / 2
    )
    sqrt(max(radio * radio - baja * baja, 0));

function claro_rueda_cuchilla(x) =
    let (
        px = abs(x) - alcance_rueda_a_la_cuchilla(),
        py = y_via() - (ancho_rueda_loca + 6) / 2
    )
    sqrt(px * px + py * py) - diametro_cuchilla / 2;

function radio_nucleo() = diametro_faldon_exterior() / 2 + margen_nucleo;

module cilindro_placa(radio) {
    cylinder(h = espesor_placa, r = radio, $fn = 28);
}

module brazo(x, y) {
    hull() {
        cilindro_placa(ancho_brazo / 2);
        translate([x, y, 0])
            cilindro_placa(ancho_brazo / 2);
    }
}

module placa() {
    translate([0, 0, -espesor_placa]) {
        cylinder(h = espesor_placa, r = radio_nucleo(), $fn = 80);
        for (lado = [-1, 1]) {
            brazo(x_agujeros_tt(), lado * y_via());
            brazo(x_rueda(), lado * y_via());
            hull()
                for (sentido = [-1, 1])
                    translate([
                        x_agujeros_tt(),
                        lado * y_via() + sentido * separacion_agujeros_tt / 2,
                        0
                    ])
                        cilindro_placa(6);
            hull()
                for (sx = [-1, 1], sentido = [-1, 1])
                    translate([
                        x_rueda() + sx * 12,
                        lado * y_via() + sentido * centro_oreja(luz_rueda(), espesor_oreja_rueda),
                        0
                    ])
                        cilindro_placa(6);
        }
        // Los cuatro tornillos del gabinete, unidos al núcleo.
        hull() {
            translate([centro_gabinete_x - separacion_gabinete_x, 0, 0])
                cilindro_placa(10);
            for (sx = [-1, 1], sy = [-1, 1])
                translate([
                    centro_gabinete_x + sx * separacion_gabinete_x / 2,
                    sy * separacion_gabinete_y / 2,
                    0
                ])
                    cilindro_placa(7);
        }
    }
}

// Oreja colgada de la placa. Ancha arriba, más angosta abajo.
// El espesor queda en X y el ancho en Y.
module oreja(ancho_arriba, ancho_abajo, alto, espesor) {
    translate([0, 0, -espesor_placa])
        rotate([0, -90, 0])
            linear_extrude(height = espesor, center = true)
                polygon([
                    [0.5, -ancho_arriba / 2],
                    [0.5, ancho_arriba / 2],
                    [-alto, ancho_abajo / 2],
                    [-alto, -ancho_abajo / 2]
                ]);
}

// Gota con la punta hacia abajo del modelo. Al imprimir, esa punta queda arriba.
module gota_horizontal(largo, diametro, eje) {
    radio = diametro / 2;
    // La punta queda en -Z del modelo, que es arriba cuando la placa apoya en la cama.
    perfil = eje == "x"
        ? concat(
            [for (angulo = [45:15:315]) [radio * cos(angulo), radio * sin(angulo)]],
            [[radio * sqrt(2), 0]]
        )
        : concat(
            [for (angulo = [315:15:585]) [radio * cos(angulo), radio * sin(angulo)]],
            [[0, -radio * sqrt(2)]]
        );
    rotate(eje == "x" ? [0, 90, 0] : [90, 0, 0])
        linear_extrude(height = largo, center = true)
            polygon(perfil);
}

module solido() {
    placa();
    for (lado = [-1, 1]) {
        translate([x_rueda(), lado * y_via(), 0])
            for (sentido = [-1, 1])
                translate([0, sentido * centro_oreja(luz_rueda(), espesor_oreja_rueda), 0])
                    rotate([0, 0, 90])
                        oreja(28, 18, altura_eje_tt + 12, espesor_oreja_rueda);
    }
}

module cortes() {
    translate([0, 0, -espesor_placa - 0.2])
        cylinder(
            h = espesor_placa + 0.4,
            d = diametro_hombro + holgura_hombro_chasis,
            $fn = 80
        );
    for (indice = [0:cantidad_tornillos_tapa - 1])
        rotate([0, 0, angulo_tornillo_tapa(indice)])
            translate([radio_tornillos_tapa(), 0, 0])
                avellanado_inferior(diametro_tornillo_tapa + 0.1);
    for (sx = [-1, 1], sy = [-1, 1])
        translate([
            centro_gabinete_x + sx * separacion_gabinete_x / 2,
            sy * separacion_gabinete_y / 2,
            0
        ])
            avellanado_superior(3.3);
    for (lado = [-1, 1]) {
        for (sentido = [-1, 1])
            translate([
                x_agujeros_tt(),
                lado * y_via() + sentido * separacion_agujeros_tt / 2,
                0
            ])
                avellanado_superior(diametro_paso_tt);
        translate([x_rueda(), lado * y_via(), z_eje()])
            gota_horizontal(luz_rueda() + 2 * espesor_oreja_rueda + 4, diametro_agujero_eje(), "y");
    }
}

module avellanado_inferior(diametro_paso) {
    translate([0, 0, -espesor_placa - 0.2])
        cylinder(h = espesor_placa + 0.4, d = diametro_paso, $fn = 20);
    translate([0, 0, -espesor_placa - 0.02])
        cylinder(
            h = altura_cabeza_avellanada + 0.02,
            d1 = diametro_cabeza_avellanada,
            d2 = diametro_paso,
            $fn = 28
        );
}

module avellanado_superior(diametro_paso) {
    translate([0, 0, -espesor_placa - 0.2])
        cylinder(h = espesor_placa + 0.4, d = diametro_paso, $fn = 20);
    translate([0, 0, -altura_cabeza_avellanada])
        cylinder(
            h = altura_cabeza_avellanada + 0.04,
            d1 = diametro_paso,
            d2 = diametro_cabeza_avellanada,
            $fn = 28
        );
}

module chasis() {
    difference() {
        solido();
        cortes();
    }
}

module verificar_chasis() {
    assert(despegue_cuchilla() > 2,
        "El hombro no atraviesa la placa. Bajá espesor_placa o subí saliente_hombro.");
    assert(claro_suelo_cuchilla() > 8,
        "La cuchilla queda demasiado cerca del suelo.");
    assert(claro_rueda_cuchilla(x_eje_motor()) > 6,
        "La rueda del motor pisa la cuchilla.");
    assert(claro_rueda_cuchilla(x_rueda()) > 6,
        "La rueda loca pisa la cuchilla.");
    assert(centro_gabinete_x - separacion_gabinete_x / 2 > diametro_faldon_exterior() / 2 + 6,
        "Los anclajes del gabinete pisan el reductor.");
    assert(altura_cabeza_avellanada + 1.5 < espesor_placa,
        "La placa es fina para el avellanado M3.");
    assert(radio_nucleo() > radio_tornillos_tapa() + diametro_cabeza_avellanada / 2 + 2,
        "El núcleo no cubre los tornillos del reductor.");
    assert(y_via() + centro_oreja(luz_rueda(), espesor_oreja_rueda) + espesor_oreja_rueda / 2 < ancho_chasis / 2 - 2,
        "La oreja de la rueda loca se sale de la placa.");
    assert(x_extremo_cilindro() >= -largo_chasis / 2,
        "La caja del motor se sale por atrás.");
    assert(y_via() + separacion_agujeros_tt / 2 + 4 < ancho_chasis / 2,
        "El tornillo del motor se sale de la placa.");
    assert(claro_motor_cuchilla() > 8,
        "El motor entra en el círculo de la cuchilla.");
    assert(x_eje_motor() - x_agujeros_tt() > 8,
        "El tornillo del motor queda muy cerca del eje de la rueda.");
}

function claro_motor_cuchilla() =
    let (
        x = abs(x_extremo_eje()),
        y = y_via() - ancho_caja_tt / 2
    )
    sqrt(x * x + y * y) - diametro_cuchilla / 2;

echo(str("Chasis ", largo_chasis, " x ", ancho_chasis, " mm, placa de ", espesor_placa, " mm"));
echo(str(
    "Agujero central ", mm(diametro_hombro + holgura_hombro_chasis),
    " mm. Seis M3 en radio ", mm(radio_tornillos_tapa()), " mm, avellanados del lado de la cuchilla"
));
echo(str(
    "Tornillos del reductor al chasis: M3 x ",
    ceil((largo_stack_carcasa() + espesor_placa + 5) / 5) * 5, " mm"
));
echo(str(
    "Con ruedas de ", diametro_rueda,
    " mm la cuchilla queda a ", mm(claro_suelo_cuchilla()), " mm del suelo"
));
echo(str("Holgura entre rueda y cuchilla: ", mm(claro_rueda_cuchilla(x_eje_motor())), " mm"));
echo(str(
    "Motor amarillo: cilindro hacia atrás, a 90 grados del eje de la rueda. Tornillos M3 x ",
    ceil((espesor_placa + alto_caja_tt + 4) / 5) * 5
));

verificar_chasis();

// La cara superior queda sobre la cama.
mirror([0, 0, 1])
    chasis();
