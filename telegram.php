<?php
    date_default_timezone_set('America/Mexico_City');
    // ===== PEGA AQUÍ TUS DATOS DE TELEGRAM =====
    $TELEGRAM_TOKEN   = 'PEGA_AQUI_EL_TOKEN';
    $TELEGRAM_CHAT_ID = 'PEGA_AQUI_TU_CHAT_ID';
    // ===========================================

    // Manda un mensaje al chat de Telegram. Regresa true si llegó.
    function enviarTelegram($texto) {
        global $TELEGRAM_TOKEN, $TELEGRAM_CHAT_ID;
        $url  = 'https://api.telegram.org/bot' . $TELEGRAM_TOKEN . '/sendMessage';
        $datos = http_build_query(array('chat_id' => $TELEGRAM_CHAT_ID, 'text' => $texto));
        $ctx = stream_context_create(array('http' => array(
            'method'  => 'POST',
            'header'  => "Content-Type: application/x-www-form-urlencoded\r\n",
            'content' => $datos,
            'timeout' => 3            // para que el ESP32 no se quede esperando
        )));
        $respuesta = @file_get_contents($url, false, $ctx);
        return $respuesta !== false && strpos($respuesta, '"ok":true') !== false;
    }
?>
