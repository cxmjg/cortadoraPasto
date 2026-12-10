// Cuchilla de reemplazo. El centro mide 7 mm y llena el tramo liso junto con la arandela de 1 mm.
// Agujero de 25 mm, apretada entre el hombro de 32 mm y la arandela.
// Desde el borde del centro, en 3 mm de largo, baja de 7 mm a 3 mm. El filo y los brazos son de 3 mm.
// El largo es 130 mm, el mismo que usa el chasis. No lo pases: las ruedas quedan a 6 mm.
//
// Es chapa, no una pieza para imprimir en plástico.
// El filo está del lado del pasto, cruza los 3 mm y llega hasta la esquina de la punta.
// Los dientes están calados 3 mm hacia adentro del borde y siguen ese mismo ángulo.
// sentido_giro = 1 corta en sentido antihorario mirando esa cara.
// La flecha de cada brazo apunta hacia donde se mueve ese brazo.
// Si el motor gira al revés, poné sentido_giro = -1.
include <../reductor/parametros.scad>

/* [Cuchilla] */
diametro_cuchilla = 130;
// El centro tiene que tapar el hombro de 32 mm para que la arandela apriete parejo.
diametro_centro = 44;
sentido_giro = 1;
espesor_centro = 7;
espesor_filo = 3;
// Desde el borde del centro hasta el espesor del filo.
largo_bajada = 3;
// Cuánto entra el filo en la cara de arriba.
ancho_filo = 5;
// Profundidad del calado, hacia adentro del borde. La punta queda sobre el borde.
alto_diente = 3;

paso_diente = 6;
// El valle cae a la mitad del paso.
avance_punta = 0.5;
// Arranque del filo, medido sobre el borde desde el disco.
margen_dientes = 16;

// Borde de adelante del brazo de +X. La punta es recta y sus dos esquinas
// apoyan en el círculo de 130 mm, así no pasa el largo del chasis.
p_raiz = [5.4, 21.3];
p_extremo = [64.69, 6.37];
extremo_atras = [64.51, -8];
function largo_filo() = norm(p_extremo - p_raiz);
function tangente_filo() = (p_extremo - p_raiz) / largo_filo();
function normal_filo() = [-tangente_filo().y, tangente_filo().x];
function sobre_filo(s) = p_raiz + tangente_filo() * s;
function cantidad_dientes() = floor((largo_filo() - 3 - margen_dientes) / paso_diente);
// Valle del diente: 3 mm hacia adentro. La punta es el propio borde.
function fondo_diente(i) =
    sobre_filo(margen_dientes + (i + avance_punta) * paso_diente) - normal_filo() * alto_diente;

function punta_borde(i) = sobre_filo(margen_dientes + i * paso_diente);

function perfil_brazo() = concat(
    [p_raiz, sobre_filo(margen_dientes)],
    [
        for (i = [0:cantidad_dientes() - 1]) each [
            fondo_diente(i),
            punta_borde(i + 1)
        ]
    ],
    [
        p_extremo,
        extremo_atras,
        [8, -8]
    ]
);

function puntos_filo() = concat(
    [sobre_filo(margen_dientes)],
    [
        for (i = [0:cantidad_dientes() - 1]) each [
            fondo_diente(i),
            punta_borde(i + 1)
        ]
    ],
    [p_extremo]
);

// El brazo se modela con el filo en +Y. Si el giro es horario, se espeja.
module lado_giro() {
    if (sentido_giro < 0)
        mirror([0, 1, 0])
            children();
    else
        children();
}

module brazo() {
    linear_extrude(espesor_filo)
        polygon(perfil_brazo());
}

// Anillo alrededor del centro: en 3 mm de largo baja de 7 mm a 3 mm.
module bajada() {
    rotate_extrude($fn = 80)
        polygon([
            [diametro_centro / 2, 0],
            [diametro_centro / 2, espesor_centro],
            [diametro_centro / 2 + largo_bajada, espesor_filo],
            [diametro_centro / 2 + largo_bajada, 0]
        ]);
}

// Normal hacia la chapa, caminando el borde de la raíz a la punta.
function normal_adentro(direccion) = let (u = direccion / norm(direccion)) [u.y, -u.x];

// Prisma del bisel.
module cuna(puntos) {
    hull() {
        for (p = puntos)
            translate(p)
                cube(0.02, center = true);
    }
}

// Un mismo ángulo en todo el borde, de la cara de arriba al canto de abajo.
// En cada quiebre el inglete se corta: si no, el valle se clava en el brazo.
module filos() {
    pts = puntos_filo();
    alto = espesor_filo;
    z0 = -0.03;
    z1 = alto + 0.03;
    d = ancho_filo;
    for (i = [0:len(pts) - 2]) {
        n = normal_adentro(pts[i + 1] - pts[i]);
        a = pts[i];
        b = pts[i + 1];
        cuna([
            [a.x, a.y, z0], [b.x, b.y, z0],
            [a.x, a.y, z1], [b.x, b.y, z1],
            [(a + n * d).x, (a + n * d).y, z1],
            [(b + n * d).x, (b + n * d).y, z1]
        ]);
    }
    for (i = [1:len(pts) - 2]) {
        n1 = normal_adentro(pts[i] - pts[i - 1]);
        n2 = normal_adentro(pts[i + 1] - pts[i]);
        p = pts[i];
        p1 = p + n1 * d;
        p2 = p + n2 * d;
        cuna([
            [p.x, p.y, z0], [p.x, p.y, z1],
            [p1.x, p1.y, z1], [p2.x, p2.y, z1]
        ]);
    }
}

// Pasante, en el medio del brazo. La punta mira hacia el filo:
// ese es el sentido en el que se mueve el brazo.
module flecha() {
    // En el disco, fuera del apoyo de la arandela. La punta mira el giro.
    translate([0, 18.7, -0.2])
        linear_extrude(espesor_centro + 0.4)
            polygon([
                [-2.2, 0],
                [-0.4, 1.3],
                [-0.4, 0.55],
                [2.0, 0.55],
                [2.0, -0.55],
                [-0.4, -0.55],
                [-0.4, -1.3]
            ]);
}

module cuchilla() {
    difference() {
        union() {
            cylinder(h = espesor_centro, d = diametro_centro, $fn = 80);
            bajada();
            for (vuelta = [0, 180])
                rotate([0, 0, vuelta])
                    lado_giro()
                        brazo();
        }
        translate([0, 0, -0.2])
            cylinder(h = espesor_centro + 0.4, d = diametro_hueco_pieza, $fn = 64);
        for (vuelta = [0, 180])
            rotate([0, 0, vuelta])
                lado_giro() {
                    filos();
                    flecha();
                }
    }
}

module verificar_cuchilla() {
    assert(diametro_cuchilla <= 130, "La cuchilla pisa las ruedas. El chasis está calculado para 130 mm.");
    assert(abs(espesor_centro - 7) < 0.01, "El centro tiene que medir 7 mm.");
    assert(abs(espesor_filo - 3) < 0.01, "El filo tiene que medir 3 mm.");
    assert(largo_bajada > 0 && largo_bajada <= 3,
        "La bajada de 7 a 3 mm no puede medir más de 3 mm.");
    assert(abs(espesor_centro + espesor_arandela() - espesor_pieza_giratoria) < 0.01,
        "El centro y la arandela no llenan el tramo liso.");
    assert(diametro_centro >= diametro_hombro + 4,
        "El centro no tapa el hombro. La arandela no va a apretar parejo.");
    assert(diametro_hueco_pieza < diametro_hombro,
        "El agujero es más grande que el hombro.");
    assert(abs(alto_diente - 3) < 0.01, "Los dientes van calados 3 mm.");
    assert(ancho_filo > espesor_filo,
        "El filo tiene que entrar más que el espesor para cerrar el ángulo.");
    assert(norm(p_extremo) <= diametro_cuchilla / 2 + 0.02, "La punta de adelante pasa los 130 mm.");
    assert(norm(extremo_atras) <= diametro_cuchilla / 2 + 0.02, "La punta de atrás pasa los 130 mm.");
    assert(cantidad_dientes() >= 4, "Quedaron pocos dientes sobre el filo.");
    assert(norm(punta_borde(cantidad_dientes())) <= diametro_cuchilla / 2,
        "Un diente se pasa de los 130 mm.");
    assert(norm(sobre_filo(margen_dientes)) > diametro_centro / 2,
        "Los dientes entran en el disco del centro.");
}

echo(str(
    "Cuchilla ", diametro_cuchilla, " mm. Centro ", espesor_centro,
    " mm, baja a ", espesor_filo, " mm en ", largo_bajada,
    " mm. Agujero ", diametro_hueco_pieza, " mm"
));
echo(str(
    "Filo hasta la punta, ", round(atan(espesor_filo / ancho_filo)),
    " grados. ", cantidad_dientes(),
    " dientes calados ", alto_diente, " mm. ",
    "sentido_giro = ", sentido_giro,
    ". Mirando el filo, gira en sentido ", sentido_giro < 0 ? "horario" : "antihorario"
));

verificar_cuchilla();

cuchilla();
