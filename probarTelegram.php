<?php
    // Abre esta página en el navegador para probar que el bot funciona
    include 'telegram.php';
    if (enviarTelegram("✅ Prueba del wearable: el bot está conectado.")) {
        echo "<h1>Mensaje enviado. Revisa tu Telegram.</h1>";
    } else {
        echo "<h1>No se pudo enviar.</h1><p>Revisa el token, el chat id y que la Mac tenga internet.</p>";
    }
?>
