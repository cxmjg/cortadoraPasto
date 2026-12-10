// Perfiles de evolvente y rosca.
// Lo incluye piezas.scad, que a su vez carga parametros.scad.

function inv_grados(phi) =
    (tan(phi) - phi * PI / 180) * 180 / PI;

function limitar(valor, minimo, maximo) =
    min(max(valor, minimo), maximo);

function punto_polar(radio, angulo) =
    [radio * cos(angulo), radio * sin(angulo)];

function semiangulo_diente(m, radio_prim, holgura) =
    (PI * m / 2 - holgura) * 90 / (radio_prim * PI);

// Ángulo, desde el centro del diente, de un flanco a ese radio.
// En un diente externo el flanco se cierra hacia la punta.
// En la corona el diente se cierra hacia el centro.
function angulo_flanco(radio, radio_base, semi, interno) =
    let (
        phi = acos(limitar(radio_base / max(radio, radio_base), -1, 1)),
        diferencia = inv_grados(angulo_presion) - inv_grados(phi)
    )
    interno ? semi - diferencia : semi + diferencia;

function flanco(centro, signo, r0, r1, radio_base, semi, n, interno) =
    [
        for (i = [0:n])
            let (radio = r0 + (r1 - r0) * i / n)
            punto_polar(
                radio,
                centro + signo * angulo_flanco(radio, radio_base, semi, interno)
            )
    ];

function arco(radio, a0, a1, pasos) =
    [for (i = [1:pasos - 1]) punto_polar(radio, a0 + (a1 - a0) * i / pasos)];

function puntos_tramo(centro, paso_ang, r_fondo, r_cresta, radio_base, semi, n, interno) =
    let (
        ang_cresta = angulo_flanco(r_cresta, radio_base, semi, interno),
        ang_fondo = angulo_flanco(r_fondo, radio_base, semi, interno)
    )
    concat(
        flanco(centro, -1, r_fondo, r_cresta, radio_base, semi, n, interno),
        arco(r_cresta, centro - ang_cresta, centro + ang_cresta, 4),
        flanco(centro, 1, r_cresta, r_fondo, radio_base, semi, n, interno),
        arco(r_fondo, centro + ang_fondo, centro + paso_ang - ang_fondo, 3)
    );

// interno = false: contorno del engranaje.
// interno = true: hueco de la corona (los dientes quedan en el material que lo rodea).
function puntos_perfil(dientes, interno, holgura, n) =
    let (
        m = modulo(),
        radio_prim = m * dientes / 2,
        radio_base = radio_prim * cos(angulo_presion),
        r_fondo = interno
            ? radio_prim + 1.25 * m
            : max(m * 0.35, radio_prim - 1.25 * m),
        r_cresta = interno ? radio_prim - m : radio_prim + m,
        semi = semiangulo_diente(m, radio_prim, holgura),
        paso_ang = 360 / dientes
    )
    [
        for (k = [0:dientes - 1])
            for (p = puntos_tramo(
                k * paso_ang, paso_ang, r_fondo, r_cresta, radio_base, semi, n, interno
            ))
                p
    ];

module perfil_externo(dientes, altura, holgura, n) {
    linear_extrude(height = altura, convexity = 8)
        polygon(puntos_perfil(dientes, false, holgura, n));
}

module engranaje_externo(dientes, altura, agujero, holgura) {
    n = $preview ? 5 : 10;
    if (agujero > 0)
        difference() {
            perfil_externo(dientes, altura, holgura, n);
            translate([0, 0, -0.2])
                cylinder(h = altura + 0.4, d = agujero, $fn = 36);
        }
    else
        perfil_externo(dientes, altura, holgura, n);
}

module hueco_corona(altura, holgura) {
    n = $preview ? 4 : 8;
    rotate([0, 0, fase_corona()])
        linear_extrude(height = altura, convexity = 10)
            polygon(puntos_perfil(dientes_corona(), true, holgura, n));
}
