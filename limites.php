<?php
    // Rangos para generar alertas (los usan los insertar*.php y el dashboard)
    $LIM = [
        'pulsoMin' => 50,   'pulsoMax' => 120,    // BPM
        'tempMin'  => 30,   'tempMax'  => 37.5,   // °C de piel
        'spo2Min'  => 92,                         // % de oxígeno
        'caida'    => 2.0,                        // g: movimiento brusco = posible caída
        'reposo'   => 0.15                        // g: debajo de esto la persona está quieta
    ];
?>
