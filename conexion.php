<?php
    ini_set('display_errors', 1);
    ini_set('display_startup_errors', 1);
    error_reporting(E_ALL);

    try {
        // Base de datos oficial del dispositivo
        $pdo = new PDO('mysql:host=localhost;dbname=WearableIoT;charset=utf8mb4', 'root', '');
        $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
        echo '<h1>Conexion exitosa a la Base de datos</h1>';
    } catch(PDOException $e) {
        echo 'Error al conectarse a la BD';
        print 'Error, ' . $e->getMessage();
        die();
    }
?>
