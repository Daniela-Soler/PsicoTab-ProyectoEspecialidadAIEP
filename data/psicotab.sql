-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Servidor: 127.0.0.1:3306
-- Tiempo de generación: 05-12-2026 a las 03:17:09
-- Versión del servidor: 10.4.32-MariaDB
-- Versión de PHP: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Base de datos: `psicotab`
--

DELIMITER $$
--
-- Procedimientos
--
DROP PROCEDURE IF EXISTS `sp_actualizar_observaciones`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_actualizar_observaciones` (IN `p_id_evaluacion` INT, IN `p_id_evaluador` INT, IN `p_observaciones` TEXT)   BEGIN
    UPDATE EvaluacionGeneral 
    SET Observaciones = p_observaciones 
    WHERE ID_Evaluacion = p_id_evaluacion 
      AND id_evaluador = p_id_evaluador;
END$$

DROP PROCEDURE IF EXISTS `sp_buscar_paciente`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_buscar_paciente` (IN `p_id_evaluador` INT, IN `p_busqueda` VARCHAR(150))   BEGIN
    SELECT DISTINCT 
        P.ID_Paciente,
        P.RUT,
        P.Nombre,
        P.Fecha_Nacimiento,
        P.Sexo
    FROM Paciente P
    INNER JOIN EvaluacionGeneral EG ON P.ID_Paciente = EG.id_paciente
    WHERE EG.id_evaluador = p_id_evaluador
      AND (
          P.RUT LIKE CONCAT('%', p_busqueda, '%') 
          OR P.Nombre LIKE CONCAT('%', p_busqueda, '%')
      )
    LIMIT 10;
END$$

DROP PROCEDURE IF EXISTS `sp_completar_idempotencia`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_completar_idempotencia` (IN `p_id_evaluador` INT, IN `p_idempotency_key` VARCHAR(100), IN `p_id_evaluacion` INT)   BEGIN
    UPDATE IdempotenciaEvaluaciones
    SET estado = 'completado',
        id_evaluacion = p_id_evaluacion
    WHERE id_evaluador = p_id_evaluador
      AND idempotency_key = p_idempotency_key;
END$$

DROP PROCEDURE IF EXISTS `sp_crear_evaluacion`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_crear_evaluacion` (IN `p_contexto` ENUM('CESFAM','Educacional','Particular'), IN `p_id_paciente` INT, IN `p_id_evaluador` INT, IN `p_observaciones` TEXT)   BEGIN
    INSERT INTO EvaluacionGeneral (ContextoInstitucional, id_paciente, id_evaluador, Observaciones)
    VALUES (p_contexto, p_id_paciente, p_id_evaluador, p_observaciones);

    SELECT LAST_INSERT_ID() AS ID_Evaluacion;
END$$

DROP PROCEDURE IF EXISTS `sp_crear_paciente`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_crear_paciente` (IN `p_rut` VARCHAR(15), IN `p_nombre` VARCHAR(150), IN `p_fecha_nacimiento` DATE, IN `p_sexo` ENUM('F','M','Otro'))   BEGIN
    DECLARE v_id_paciente INT DEFAULT NULL;

    -- 1. Buscamos silenciosamente si el RUT ya existe
    SELECT ID_Paciente INTO v_id_paciente
    FROM Paciente
    WHERE RUT = p_rut
    LIMIT 1;

    -- 2. Si no existe, lo insertamos con un UUID automático
    IF v_id_paciente IS NULL THEN
        INSERT INTO Paciente (Codigo_Paciente, RUT, Nombre, Fecha_Nacimiento, Sexo)
        VALUES (UUID(), p_rut, p_nombre, p_fecha_nacimiento, p_sexo);
        
        SET v_id_paciente = LAST_INSERT_ID();
    END IF;

    -- 3. Devolvemos siempre el ID_Paciente (sea nuevo o existente)
    SELECT v_id_paciente AS ID_Paciente;
END$$

DROP PROCEDURE IF EXISTS `sp_guardar_asrs`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_guardar_asrs` (IN `p_id_evaluacion` INT, IN `p_item1` TINYINT UNSIGNED, IN `p_item2` TINYINT UNSIGNED, IN `p_item3` TINYINT UNSIGNED, IN `p_item4` TINYINT UNSIGNED, IN `p_item5` TINYINT UNSIGNED, IN `p_item6` TINYINT UNSIGNED, IN `p_aciertos_umbral` TINYINT UNSIGNED, IN `p_resultado_tamizaje` ENUM('Positivo','Negativo'))   BEGIN
    INSERT INTO ASRS (
        id_evaluacionA,
        item1a, item2a, item3a, item4a, item5a, item6a,
        AciertosUmbral, ResultadoTamizaje
    ) VALUES (
        p_id_evaluacion,
        p_item1, p_item2, p_item3, p_item4, p_item5, p_item6,
        p_aciertos_umbral, p_resultado_tamizaje
    );
END$$

DROP PROCEDURE IF EXISTS `sp_guardar_gad7`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_guardar_gad7` (IN `p_id_evaluacion` INT, IN `p_item1` TINYINT UNSIGNED, IN `p_item2` TINYINT UNSIGNED, IN `p_item3` TINYINT UNSIGNED, IN `p_item4` TINYINT UNSIGNED, IN `p_item5` TINYINT UNSIGNED, IN `p_item6` TINYINT UNSIGNED, IN `p_item7` TINYINT UNSIGNED, IN `p_puntaje_total` TINYINT UNSIGNED, IN `p_nivel_ansiedad` ENUM('Mínima','Leve','Moderada','Grave'))   BEGIN
    INSERT INTO GAD7 (
        id_evaluacionG,
        item1g, item2g, item3g, item4g, item5g, item6g, item7g,
        PuntajeTotal_GAD7, NivelAnsiedad
    ) VALUES (
        p_id_evaluacion,
        p_item1, p_item2, p_item3, p_item4, p_item5, p_item6, p_item7,
        p_puntaje_total, p_nivel_ansiedad
    );
END$$

DROP PROCEDURE IF EXISTS `sp_guardar_phq9`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_guardar_phq9` (IN `p_id_evaluacion` INT, IN `p_item1` TINYINT UNSIGNED, IN `p_item2` TINYINT UNSIGNED, IN `p_item3` TINYINT UNSIGNED, IN `p_item4` TINYINT UNSIGNED, IN `p_item5` TINYINT UNSIGNED, IN `p_item6` TINYINT UNSIGNED, IN `p_item7` TINYINT UNSIGNED, IN `p_item8` TINYINT UNSIGNED, IN `p_item9` TINYINT UNSIGNED, IN `p_puntaje_total` TINYINT UNSIGNED, IN `p_nivel_severidad` ENUM('Mínima','Leve','Moderada','Moderadamente grave','Grave'), IN `p_alerta_autolesiva` BOOLEAN)   BEGIN
    INSERT INTO PHQ9 (
        id_evaluacionP,
        item1p, item2p, item3p, item4p, item5p, item6p, item7p, item8p, item9p,
        PuntajeTotal_PHQ9, NivelSeveridad, AlertaAutolesiva
    ) VALUES (
        p_id_evaluacion,
        p_item1, p_item2, p_item3, p_item4, p_item5, p_item6, p_item7, p_item8, p_item9,
        p_puntaje_total, p_nivel_severidad, p_alerta_autolesiva
    );
END$$

DROP PROCEDURE IF EXISTS `sp_guardar_whodas`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_guardar_whodas` (IN `p_id_evaluacion` INT, IN `p_item1` TINYINT UNSIGNED, IN `p_item2` TINYINT UNSIGNED, IN `p_item3` TINYINT UNSIGNED, IN `p_item4` TINYINT UNSIGNED, IN `p_item5` TINYINT UNSIGNED, IN `p_item6` TINYINT UNSIGNED, IN `p_item7` TINYINT UNSIGNED, IN `p_item8` TINYINT UNSIGNED, IN `p_item9` TINYINT UNSIGNED, IN `p_item10` TINYINT UNSIGNED, IN `p_item11` TINYINT UNSIGNED, IN `p_item12` TINYINT UNSIGNED, IN `p_puntaje_bruto` TINYINT UNSIGNED, IN `p_porcentaje_limitacion` DECIMAL(5,2) UNSIGNED, IN `p_nivel_limitacion` ENUM('Ninguna','Leve','Moderada','Severa','Extrema'))   BEGIN
    INSERT INTO WHODAS (
        id_evaluacionW,
        item1w, item2w, item3w, item4w, item5w, item6w,
        item7w, item8w, item9w, item10w, item11w, item12w,
        PuntajeBruto, PorcentajeLimitacion, NivelLimitacion
    ) VALUES (
        p_id_evaluacion,
        p_item1, p_item2, p_item3, p_item4, p_item5, p_item6,
        p_item7, p_item8, p_item9, p_item10, p_item11, p_item12,
        p_puntaje_bruto, p_porcentaje_limitacion, p_nivel_limitacion
    );
END$$

DROP PROCEDURE IF EXISTS `sp_liberar_idempotencia`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_liberar_idempotencia` (IN `p_id_evaluador` INT, IN `p_idempotency_key` VARCHAR(100))   BEGIN
    DELETE FROM IdempotenciaEvaluaciones
    WHERE id_evaluador = p_id_evaluador
      AND idempotency_key = p_idempotency_key
      AND estado = 'procesando';
END$$

DROP PROCEDURE IF EXISTS `sp_login_evaluador`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_login_evaluador` (IN `p_correo` VARCHAR(255))   BEGIN
    SELECT ID_Evaluador, Nombre, Clave 
    FROM Evaluador 
    WHERE Correo = p_correo 
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_obtener_estadisticas_dashboard`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_obtener_estadisticas_dashboard` (IN `p_id_evaluador` INT)   BEGIN
    DECLARE total_evaluaciones INT;
    DECLARE alertas_criticas INT;

    -- Contar solo las evaluaciones de este evaluador
    SELECT COUNT(ID_Evaluacion) INTO total_evaluaciones 
    FROM EvaluacionGeneral
    WHERE id_evaluador = p_id_evaluador;

    -- Contar solo alertas autolesivas de evaluaciones de este evaluador
    SELECT COUNT(T1.ID_PHQ9) INTO alertas_criticas 
    FROM PHQ9 T1
    INNER JOIN EvaluacionGeneral EG ON T1.id_evaluacionP = EG.ID_Evaluacion
    WHERE T1.AlertaAutolesiva = TRUE 
      AND EG.id_evaluador = p_id_evaluador;

    SELECT total_evaluaciones AS TotalEvaluaciones, alertas_criticas AS AlertasCriticas;
END$$

DROP PROCEDURE IF EXISTS `sp_obtener_informe_completo`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_obtener_informe_completo` (IN `p_id_evaluacion` INT, IN `p_id_evaluador` INT)   BEGIN
    SELECT * 
    FROM vw_informe_completo 
    WHERE ID_Evaluacion = p_id_evaluacion 
      AND ID_Evaluador = p_id_evaluador 
    LIMIT 1;
END$$

DROP PROCEDURE IF EXISTS `sp_obtener_registros_dashboard`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_obtener_registros_dashboard` (IN `p_id_evaluador` INT, IN `p_busqueda` VARCHAR(255))   BEGIN
    SELECT 
        EG.ID_Evaluacion,
        P.RUT AS Identificador,
        P.Nombre AS Paciente,
        EG.Fecha_hora AS Fecha,
        -- Concatenamos inteligentemente los nombres de los tests que sí existen en la evaluación
        CONCAT_WS(', ', 
            IF(T1.ID_PHQ9 IS NOT NULL, 'PHQ-9', NULL),
            IF(T2.ID_GAD7 IS NOT NULL, 'GAD-7', NULL),
            IF(T3.ID_ASRS IS NOT NULL, 'ASRS v1.1', NULL),
            IF(T4.ID_WHODAS IS NOT NULL, 'WHODAS 2.0', NULL)
        ) AS BateriasAplicadas,
        -- Evaluamos la alerta del PHQ-9 (Si no se aplicó, mandamos 'N/A')
        IF(T1.ID_PHQ9 IS NOT NULL, 
            IF(T1.AlertaAutolesiva = 1, 'Crítica', 'Negativa'), 
        'N/A') AS AlertaPHQ9
    FROM EvaluacionGeneral EG
    INNER JOIN Paciente P ON EG.id_paciente = P.ID_Paciente
    LEFT JOIN PHQ9 T1 ON EG.ID_Evaluacion = T1.id_evaluacionP
    LEFT JOIN GAD7 T2 ON EG.ID_Evaluacion = T2.id_evaluacionG
    LEFT JOIN ASRS T3 ON EG.ID_Evaluacion = T3.id_evaluacionA
    LEFT JOIN WHODAS T4 ON EG.ID_Evaluacion = T4.id_evaluacionW
    WHERE EG.id_evaluador = p_id_evaluador
      AND (
        p_busqueda IS NULL 
        OR p_busqueda = '' 
        OR P.RUT LIKE CONCAT('%', p_busqueda, '%') 
        OR P.Nombre LIKE CONCAT('%', p_busqueda, '%')
      )
    ORDER BY EG.Fecha_hora DESC;
END$$

DROP PROCEDURE IF EXISTS `sp_reservar_idempotencia`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_reservar_idempotencia` (IN `p_id_evaluador` INT, IN `p_idempotency_key` VARCHAR(100))   BEGIN
    DECLARE v_estado VARCHAR(20);
    DECLARE v_id_evaluacion INT;

    SELECT estado, id_evaluacion
    INTO v_estado, v_id_evaluacion
    FROM IdempotenciaEvaluaciones
    WHERE id_evaluador = p_id_evaluador
      AND idempotency_key = p_idempotency_key
    LIMIT 1;

    IF v_estado IS NOT NULL THEN
        SELECT v_estado AS estado_resultado, v_id_evaluacion AS id_evaluacion;
    ELSE
        INSERT INTO IdempotenciaEvaluaciones (id_evaluador, idempotency_key, estado)
        VALUES (p_id_evaluador, p_idempotency_key, 'procesando');

        SELECT 'nuevo' AS estado_resultado, NULL AS id_evaluacion;
    END IF;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `asrs`
--

DROP TABLE IF EXISTS `asrs`;
CREATE TABLE `asrs` (
  `ID_ASRS` int(11) NOT NULL,
  `id_evaluacionA` int(11) NOT NULL,
  `item1a` tinyint(3) UNSIGNED NOT NULL,
  `item2a` tinyint(3) UNSIGNED NOT NULL,
  `item3a` tinyint(3) UNSIGNED NOT NULL,
  `item4a` tinyint(3) UNSIGNED NOT NULL,
  `item5a` tinyint(3) UNSIGNED NOT NULL,
  `item6a` tinyint(3) UNSIGNED NOT NULL,
  `AciertosUmbral` tinyint(3) UNSIGNED NOT NULL,
  `ResultadoTamizaje` enum('Positivo','Negativo') NOT NULL
) ;

--
-- Volcado de datos para la tabla `asrs`
--

INSERT INTO `asrs` (`ID_ASRS`, `id_evaluacionA`, `item1a`, `item2a`, `item3a`, `item4a`, `item5a`, `item6a`, `AciertosUmbral`, `ResultadoTamizaje`) VALUES
(1, 3, 2, 3, 1, 0, 4, 2, 3, 'Positivo'),
(2, 6, 2, 3, 2, 3, 1, 2, 4, 'Positivo'),
(3, 10, 2, 0, 1, 4, 2, 1, 2, 'Negativo'),
(4, 32, 2, 1, 1, 3, 3, 2, 3, 'Negativo'),
(5, 33, 3, 4, 1, 0, 3, 4, 4, 'Positivo'),
(6, 34, 0, 0, 0, 0, 0, 0, 0, 'Negativo'),
(7, 35, 4, 2, 3, 4, 3, 4, 6, 'Positivo'),
(8, 46, 1, 3, 2, 1, 1, 0, 2, 'Negativo'),
(9, 47, 3, 1, 0, 4, 0, 0, 2, 'Negativo'),
(10, 48, 0, 1, 0, 1, 0, 0, 0, 'Negativo'),
(11, 51, 2, 3, 1, 2, 0, 1, 2, 'Negativo'),
(12, 53, 0, 1, 2, 1, 1, 0, 1, 'Negativo');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `evaluaciongeneral`
--

DROP TABLE IF EXISTS `evaluaciongeneral`;
CREATE TABLE `evaluaciongeneral` (
  `ID_Evaluacion` int(11) NOT NULL,
  `ContextoInstitucional` enum('CESFAM','Educacional','Particular') NOT NULL,
  `id_paciente` int(11) NOT NULL,
  `id_evaluador` int(11) NOT NULL,
  `Fecha_hora` datetime DEFAULT current_timestamp(),
  `Observaciones` text DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `evaluaciongeneral`
--

INSERT INTO `evaluaciongeneral` (`ID_Evaluacion`, `ContextoInstitucional`, `id_paciente`, `id_evaluador`, `Fecha_hora`, `Observaciones`) VALUES
(3, 'CESFAM', 1, 1, '2026-11-12 15:01:35', 'Paciente presenta leve mejoría en los indicadores de ansiedad. Se sugiere mantener el tratamiento actual.'),
(4, 'CESFAM', 2, 1, '2026-11-19 19:01:35', 'Paciente colaboradora durante la sesión de prueba.'),
(6, 'CESFAM', 2, 1, '2026-11-19 19:03:55', 'Prueba de batería completa.'),
(7, 'CESFAM', 2, 1, '2026-11-19 19:05:11', 'Prueba de batería completa.'),
(9, 'Particular', 1, 1, '2026-11-20 01:09:23', 'holi, todo bien'),
(10, 'Particular', 3, 1, '2026-11-30 22:20:54', '<script>alert(1)</script>'),
(11, 'CESFAM', 4, 3, '2026-12-02 16:48:58', ''),
(12, 'CESFAM', 4, 3, '2026-12-02 16:49:45', ''),
(13, 'CESFAM', 4, 3, '2026-12-02 16:51:07', ''),
(14, 'CESFAM', 4, 3, '2026-12-02 16:51:42', ''),
(15, 'CESFAM', 4, 3, '2026-12-02 16:52:08', ''),
(16, 'CESFAM', 4, 3, '2026-12-02 16:52:49', ''),
(17, 'CESFAM', 4, 3, '2026-12-02 16:53:20', ''),
(18, 'CESFAM', 4, 3, '2026-12-02 16:54:04', ''),
(19, 'CESFAM', 4, 3, '2026-12-02 16:54:38', ''),
(20, 'CESFAM', 4, 3, '2026-12-02 16:56:15', ''),
(21, 'CESFAM', 5, 3, '2026-12-02 17:28:31', ''),
(22, 'CESFAM', 5, 3, '2026-12-02 17:32:38', ''),
(23, 'CESFAM', 5, 3, '2026-12-02 17:32:57', ''),
(24, 'CESFAM', 4, 3, '2026-12-02 20:20:50', ''),
(25, 'CESFAM', 4, 3, '2026-12-02 20:21:12', ''),
(26, 'CESFAM', 4, 3, '2026-12-02 20:22:03', ''),
(27, 'CESFAM', 4, 3, '2026-12-02 20:22:39', ''),
(28, 'CESFAM', 4, 3, '2026-12-02 20:23:05', ''),
(29, 'CESFAM', 4, 3, '2026-12-02 20:23:41', ''),
(30, 'CESFAM', 4, 3, '2026-12-02 20:24:15', ''),
(31, 'CESFAM', 4, 3, '2026-12-02 20:24:40', ''),
(32, 'CESFAM', 5, 3, '2026-12-02 20:36:07', ''),
(33, 'CESFAM', 5, 3, '2026-12-02 20:36:46', ''),
(34, 'CESFAM', 5, 3, '2026-12-02 20:37:58', ''),
(35, 'CESFAM', 5, 3, '2026-12-02 20:38:25', ''),
(36, 'CESFAM', 4, 3, '2026-12-02 23:34:37', ''),
(37, 'CESFAM', 4, 3, '2026-12-02 23:35:47', ''),
(38, 'CESFAM', 4, 3, '2026-12-02 23:36:23', ''),
(39, 'CESFAM', 4, 3, '2026-12-02 23:46:55', ''),
(40, 'CESFAM', 4, 3, '2026-12-02 23:47:36', ''),
(41, 'CESFAM', 4, 3, '2026-12-02 23:48:26', ''),
(42, 'CESFAM', 4, 3, '2026-12-02 23:49:13', ''),
(43, 'CESFAM', 4, 3, '2026-12-02 23:50:12', ''),
(44, 'CESFAM', 4, 3, '2026-12-02 23:50:46', ''),
(45, 'CESFAM', 4, 3, '2026-12-02 23:51:11', 'Manolo'),
(46, 'CESFAM', 3, 3, '2026-12-03 00:54:29', ''),
(47, 'CESFAM', 3, 3, '2026-12-03 00:57:13', 'Manolo'),
(48, 'CESFAM', 6, 1, '2026-12-03 01:35:21', '<script>alert(1)</script>'),
(49, 'CESFAM', 7, 1, '2026-12-04 15:53:19', ''),
(50, 'CESFAM', 7, 1, '2026-12-04 15:57:43', ''),
(51, 'CESFAM', 7, 1, '2026-12-04 16:05:47', ''),
(52, 'CESFAM', 7, 1, '2026-12-04 16:08:02', ''),
(53, 'CESFAM', 7, 1, '2026-12-04 23:15:31', '');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `evaluador`
--

DROP TABLE IF EXISTS `evaluador`;
CREATE TABLE `evaluador` (
  `ID_Evaluador` int(11) NOT NULL,
  `Correo` varchar(255) NOT NULL,
  `Clave` varchar(255) NOT NULL,
  `Nombre` varchar(150) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `evaluador`
--

INSERT INTO `evaluador` (`ID_Evaluador`, `Correo`, `Clave`, `Nombre`) VALUES
(1, 'psicologo@clinica.cl', '$2y$10$3uJ6LLqAhR6Pw9bOc2j3IOQZr9thjLfBksKTqSgQW/EFKIamb5pL.', 'Dr. Roberto Navarro'),
(3, 'admin@psicotab.cl', '$2y$10$02QCPiyluXVSxcFqy/o5c.RUHTvAfaJ0lBUQGkkfFV2af7XYf7oyO', 'Administrador');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `gad7`
--

DROP TABLE IF EXISTS `gad7`;
CREATE TABLE `gad7` (
  `ID_GAD7` int(11) NOT NULL,
  `id_evaluacionG` int(11) NOT NULL,
  `item1g` tinyint(3) UNSIGNED NOT NULL,
  `item2g` tinyint(3) UNSIGNED NOT NULL,
  `item3g` tinyint(3) UNSIGNED NOT NULL,
  `item4g` tinyint(3) UNSIGNED NOT NULL,
  `item5g` tinyint(3) UNSIGNED NOT NULL,
  `item6g` tinyint(3) UNSIGNED NOT NULL,
  `item7g` tinyint(3) UNSIGNED NOT NULL,
  `PuntajeTotal_GAD7` tinyint(3) UNSIGNED NOT NULL,
  `NivelAnsiedad` enum('Mínima','Leve','Moderada','Grave') NOT NULL
) ;

--
-- Volcado de datos para la tabla `gad7`
--

INSERT INTO `gad7` (`ID_GAD7`, `id_evaluacionG`, `item1g`, `item2g`, `item3g`, `item4g`, `item5g`, `item6g`, `item7g`, `PuntajeTotal_GAD7`, `NivelAnsiedad`) VALUES
(1, 3, 3, 2, 1, 0, 2, 1, 1, 10, 'Moderada'),
(2, 4, 2, 1, 2, 1, 0, 1, 1, 8, 'Leve'),
(3, 6, 2, 1, 2, 1, 0, 1, 1, 8, 'Leve'),
(4, 10, 2, 1, 1, 3, 1, 3, 2, 13, 'Moderada'),
(5, 24, 0, 0, 0, 0, 0, 0, 0, 0, 'Mínima'),
(6, 25, 1, 0, 2, 0, 1, 0, 0, 4, 'Mínima'),
(7, 26, 2, 0, 0, 0, 3, 0, 0, 5, 'Leve'),
(8, 27, 3, 0, 2, 1, 0, 1, 2, 9, 'Leve'),
(9, 28, 2, 1, 1, 2, 0, 2, 2, 10, 'Moderada'),
(10, 29, 3, 2, 1, 3, 2, 2, 1, 14, 'Moderada'),
(11, 30, 3, 2, 3, 2, 2, 3, 0, 15, 'Grave'),
(12, 31, 3, 3, 3, 3, 3, 3, 3, 21, 'Grave'),
(13, 47, 1, 1, 0, 0, 2, 1, 3, 8, 'Leve'),
(14, 49, 1, 2, 3, 2, 0, 1, 1, 10, 'Moderada'),
(15, 51, 1, 1, 1, 0, 0, 2, 0, 5, 'Leve'),
(16, 52, 1, 2, 1, 1, 0, 2, 1, 8, 'Leve'),
(17, 53, 0, 0, 2, 1, 3, 0, 0, 6, 'Leve');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `idempotenciaevaluaciones`
--

DROP TABLE IF EXISTS `idempotenciaevaluaciones`;
CREATE TABLE `idempotenciaevaluaciones` (
  `id` int(11) NOT NULL,
  `id_evaluador` int(11) NOT NULL,
  `idempotency_key` varchar(100) NOT NULL,
  `id_evaluacion` int(11) DEFAULT NULL,
  `estado` enum('procesando','completado') NOT NULL DEFAULT 'procesando',
  `creado_en` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `idempotenciaevaluaciones`
--

INSERT INTO `idempotenciaevaluaciones` (`id`, `id_evaluador`, `idempotency_key`, `id_evaluacion`, `estado`, `creado_en`) VALUES
(1, 1, '7c2e27aa-1ccf-482e-8b8d-7ce34164ff48', 10, 'completado', '2026-11-30 22:20:54'),
(2, 3, '8e76e35a-93ff-49b0-80e9-fb7f4b9b87ea', 11, 'completado', '2026-12-02 16:48:58'),
(3, 3, '331e08e9-bf7e-4f51-b824-673170b9b8e6', 12, 'completado', '2026-12-02 16:49:45'),
(4, 3, '5ee8b83c-98ee-4ddb-b0ce-ab3b4571c08f', 13, 'completado', '2026-12-02 16:51:07'),
(5, 3, '819aa124-9969-45de-8d5c-257d86270bf2', 14, 'completado', '2026-12-02 16:51:42'),
(6, 3, '0d3b1451-60cc-4536-a850-23e6bd5484a2', 15, 'completado', '2026-12-02 16:52:08'),
(7, 3, '5dc8477e-96de-4be0-837e-ec3f48f08b37', 16, 'completado', '2026-12-02 16:52:49'),
(8, 3, '15acaa65-cad2-426c-9858-22a45f511f29', 17, 'completado', '2026-12-02 16:53:20'),
(9, 3, '33ceacd6-4469-47cb-9b69-13d88ae51de1', 18, 'completado', '2026-12-02 16:54:04'),
(10, 3, '0102549c-9ddc-4614-80e8-5d74cbc88a97', 19, 'completado', '2026-12-02 16:54:38'),
(11, 3, 'fdfce91f-84be-4d03-8ae7-9273c79ab3de', 20, 'completado', '2026-12-02 16:56:15'),
(12, 3, 'cec23945-72e8-416f-a8b7-14e38ce4fab1', 21, 'completado', '2026-12-02 17:28:31'),
(13, 3, '7e0f34d9-607b-40f2-81fc-a5b52bea8d3b', 22, 'completado', '2026-12-02 17:32:38'),
(14, 3, '3749678e-6231-4184-a362-5037ded18667', 23, 'completado', '2026-12-02 17:32:57'),
(15, 3, 'e52602b3-4c71-44b6-9acc-a2e2349d352b', 24, 'completado', '2026-12-02 20:20:50'),
(16, 3, 'cc4bca06-1f10-4b12-811a-d4bf6320ebd9', 25, 'completado', '2026-12-02 20:21:12'),
(17, 3, '331e7eb8-61d1-4888-83a7-9f858078e88b', 26, 'completado', '2026-12-02 20:22:03'),
(18, 3, '5f389de1-ce50-41b2-bbbd-00b7cb0fd548', 27, 'completado', '2026-12-02 20:22:39'),
(19, 3, 'ea89f827-b522-438c-9441-4679df4e1b0d', 28, 'completado', '2026-12-02 20:23:05'),
(20, 3, 'f4bb556e-420e-4c50-9e1b-1ef74e214d36', 29, 'completado', '2026-12-02 20:23:41'),
(21, 3, '7fa3b3ef-7641-490f-9110-915dd0f9d449', 30, 'completado', '2026-12-02 20:24:15'),
(22, 3, '3c877182-45ce-4631-ad9a-9c6ceaa6b106', 31, 'completado', '2026-12-02 20:24:40'),
(23, 3, 'dbf6e685-90b4-4614-a7cf-4ba5661b79b9', 32, 'completado', '2026-12-02 20:36:07'),
(24, 3, '7b6e2ce2-9f39-43a0-9659-5166c20dfd27', 33, 'completado', '2026-12-02 20:36:46'),
(25, 3, 'ff1dc46b-8098-46f1-a0c4-52ab0b6d8f7a', 34, 'completado', '2026-12-02 20:37:58'),
(26, 3, 'd41bbc39-c331-4576-9523-9d7f18f3ea7a', 35, 'completado', '2026-12-02 20:38:25'),
(27, 3, '26ce0db5-6a5c-498f-8936-329b6f69d4b0', 36, 'completado', '2026-12-02 23:34:37'),
(28, 3, 'b6e6485c-e18d-4b6a-88f2-cbcd6d4b5502', 37, 'completado', '2026-12-02 23:35:47'),
(29, 3, '1f773c41-45e1-4740-9166-5dc17ede82be', 38, 'completado', '2026-12-02 23:36:23'),
(30, 3, 'cdbc3b0f-0e36-4310-82e3-ac215a359af6', 39, 'completado', '2026-12-02 23:46:55'),
(31, 3, '5e16e678-3658-4b1c-8a89-a76bc46c5b4b', 40, 'completado', '2026-12-02 23:47:36'),
(32, 3, '43dd8d9b-5dd9-4d4c-b052-d69943c95fb1', 41, 'completado', '2026-12-02 23:48:26'),
(33, 3, '701d1aab-1c46-43f5-89a9-ca54da0743e6', 42, 'completado', '2026-12-02 23:49:13'),
(34, 3, 'a3b33b23-d43b-4879-a387-7fa65fbc69fa', 43, 'completado', '2026-12-02 23:50:12'),
(35, 3, 'edb1cac4-194d-4329-ad1c-e85157f0e222', 44, 'completado', '2026-12-02 23:50:46'),
(36, 3, '3400bc2c-c34a-4593-a08e-6e080114ab04', 45, 'completado', '2026-12-02 23:51:11'),
(37, 3, '3d2b1168-330d-432a-a183-276f62850cdd', 46, 'completado', '2026-12-03 00:54:29'),
(38, 3, '9ccdb4c2-74d2-4026-8094-3d782cc187a8', 47, 'completado', '2026-12-03 00:57:13'),
(39, 1, '5d0cc9b9-8be0-4ba4-933b-cbcd5921a935', 48, 'completado', '2026-12-03 01:35:21'),
(40, 1, '28059871-fdf3-404d-96fa-60d89d5f0c71', 49, 'completado', '2026-12-04 15:53:19'),
(41, 1, 'ffa16441-5ae9-4854-9026-9e2bcf7375bf', 50, 'completado', '2026-12-04 15:57:43'),
(42, 1, '17239716-ac3a-4c93-a111-2b03617c6e3d', 51, 'completado', '2026-12-04 16:05:47'),
(43, 1, '9ac2bae9-cc64-4aad-9bb7-2ef03be834b6', 52, 'completado', '2026-12-04 16:08:02'),
(44, 1, '5a64a646-6b4f-418f-ba01-a5e40e61c221', 53, 'completado', '2026-12-04 23:15:31');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `paciente`
--

DROP TABLE IF EXISTS `paciente`;
CREATE TABLE `paciente` (
  `ID_Paciente` int(11) NOT NULL,
  `Codigo_Paciente` varchar(36) NOT NULL,
  `RUT` varchar(15) NOT NULL,
  `Nombre` varchar(150) NOT NULL,
  `Fecha_Nacimiento` date NOT NULL,
  `Sexo` enum('F','M','Otro') NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `paciente`
--

INSERT INTO `paciente` (`ID_Paciente`, `Codigo_Paciente`, `RUT`, `Nombre`, `Fecha_Nacimiento`, `Sexo`) VALUES
(1, '15141bf6-dec2-11f1-ae0d-5c60bae02a8a', '19876543-2', 'Rodrigo Orellana', '1995-08-15', 'F'),
(2, 'c95ed4b7-e464-11f1-8ebd-5c60bae02a8a', '19.876.543-2', 'Camila Soto', '1998-05-14', 'F'),
(3, '74565cf9-ed25-11f1-8de4-5c60bae02a8a', '19.113.493-1', 'Gerardo Gonzalez', '2001-07-07', 'M'),
(4, '69f9689e-ee89-11f1-ab47-5c60bae02a8a', '18.166.124-0', 'Margarita Sandoval', '1994-11-05', 'F'),
(5, 'f07df869-ee8e-11f1-ab47-5c60bae02a8a', '14.728.136-6', 'Azucena Ruiz Fernández', '1983-03-13', 'F'),
(6, 'f2f165fc-eed2-11f1-ab47-5c60bae02a8a', '5.246.690-3', '<script>alert(1)</script>', '1945-09-08', 'Otro'),
(7, 'f906fc92-f013-11f1-9c0f-5c60bae02a8a', '19.241.341-9', 'Pablo Velazquez', '1995-02-12', 'M');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `phq9`
--

DROP TABLE IF EXISTS `phq9`;
CREATE TABLE `phq9` (
  `ID_PHQ9` int(11) NOT NULL,
  `id_evaluacionP` int(11) NOT NULL,
  `item1p` tinyint(3) UNSIGNED NOT NULL,
  `item2p` tinyint(3) UNSIGNED NOT NULL,
  `item3p` tinyint(3) UNSIGNED NOT NULL,
  `item4p` tinyint(3) UNSIGNED NOT NULL,
  `item5p` tinyint(3) UNSIGNED NOT NULL,
  `item6p` tinyint(3) UNSIGNED NOT NULL,
  `item7p` tinyint(3) UNSIGNED NOT NULL,
  `item8p` tinyint(3) UNSIGNED NOT NULL,
  `item9p` tinyint(3) UNSIGNED NOT NULL,
  `PuntajeTotal_PHQ9` tinyint(3) UNSIGNED NOT NULL,
  `NivelSeveridad` enum('Mínima','Leve','Moderada','Moderadamente grave','Grave') NOT NULL,
  `AlertaAutolesiva` tinyint(1) DEFAULT 0
) ;

--
-- Volcado de datos para la tabla `phq9`
--

INSERT INTO `phq9` (`ID_PHQ9`, `id_evaluacionP`, `item1p`, `item2p`, `item3p`, `item4p`, `item5p`, `item6p`, `item7p`, `item8p`, `item9p`, `PuntajeTotal_PHQ9`, `NivelSeveridad`, `AlertaAutolesiva`) VALUES
(2, 3, 2, 1, 3, 0, 1, 1, 0, 2, 0, 10, 'Leve', 0),
(3, 4, 1, 2, 1, 2, 0, 1, 1, 0, 1, 9, 'Leve', 1),
(4, 6, 1, 2, 1, 2, 0, 1, 1, 0, 1, 9, 'Leve', 1),
(5, 7, 1, 2, 1, 2, 0, 1, 1, 0, 2, 10, 'Moderada', 1),
(6, 9, 1, 1, 2, 2, 0, 1, 0, 0, 0, 7, 'Leve', 0),
(7, 10, 0, 2, 2, 1, 3, 2, 1, 1, 1, 13, 'Moderada', 1),
(8, 11, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 'Mínima', 0),
(9, 12, 1, 0, 0, 2, 0, 1, 0, 0, 0, 4, 'Mínima', 0),
(10, 13, 2, 0, 0, 1, 0, 2, 0, 0, 0, 5, 'Leve', 0),
(11, 14, 3, 0, 0, 2, 0, 1, 2, 1, 0, 9, 'Leve', 0),
(12, 15, 1, 2, 2, 1, 3, 1, 0, 0, 0, 10, 'Moderada', 0),
(13, 16, 3, 2, 1, 3, 2, 2, 1, 0, 0, 14, 'Moderada', 0),
(14, 17, 3, 2, 1, 3, 2, 3, 1, 0, 0, 15, 'Moderadamente grave', 0),
(15, 18, 3, 2, 3, 2, 3, 2, 3, 1, 0, 19, 'Moderadamente grave', 0),
(16, 19, 3, 3, 2, 3, 3, 2, 2, 2, 0, 20, 'Grave', 0),
(17, 20, 3, 3, 3, 3, 3, 3, 3, 3, 0, 24, 'Grave', 0),
(18, 21, 1, 2, 0, 0, 1, 0, 1, 0, 1, 6, 'Leve', 1),
(19, 22, 1, 0, 3, 2, 1, 0, 0, 2, 2, 11, 'Moderada', 1),
(20, 23, 3, 3, 3, 3, 3, 3, 3, 3, 3, 27, 'Grave', 1),
(21, 47, 0, 2, 1, 0, 1, 2, 0, 0, 1, 7, 'Leve', 1),
(22, 51, 1, 2, 3, 3, 1, 1, 0, 0, 1, 12, 'Moderada', 1),
(23, 53, 0, 1, 0, 1, 2, 1, 1, 1, 2, 9, 'Leve', 1);

-- --------------------------------------------------------

--
-- Estructura Stand-in para la vista `vw_informe_completo`
-- (Véase abajo para la vista actual)
--
DROP VIEW IF EXISTS `vw_informe_completo`;
CREATE TABLE `vw_informe_completo` (
`ID_Evaluacion` int(11)
,`Fecha_hora` datetime
,`ContextoInstitucional` enum('CESFAM','Educacional','Particular')
,`Observaciones` text
,`ID_Evaluador` int(11)
,`Nombre_Evaluador` varchar(150)
,`ID_Paciente` int(11)
,`RUT` varchar(15)
,`Nombre_Paciente` varchar(150)
,`Fecha_Nacimiento` date
,`Sexo` enum('F','M','Otro')
,`PuntajeTotal_PHQ9` tinyint(3) unsigned
,`Nivel_PHQ9` enum('Mínima','Leve','Moderada','Moderadamente grave','Grave')
,`item9p` tinyint(3) unsigned
,`AlertaAutolesiva` tinyint(1)
,`PuntajeTotal_GAD7` tinyint(3) unsigned
,`Nivel_GAD7` enum('Mínima','Leve','Moderada','Grave')
,`Puntaje_ASRS` tinyint(3) unsigned
,`Resultado_ASRS` enum('Positivo','Negativo')
,`PuntajeBruto_WHODAS` tinyint(3) unsigned
,`Porcentaje_WHODAS` decimal(5,2) unsigned
,`Nivel_WHODAS` enum('Ninguna','Leve','Moderada','Severa','Extrema')
);

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `whodas`
--

DROP TABLE IF EXISTS `whodas`;
CREATE TABLE `whodas` (
  `ID_WHODAS` int(11) NOT NULL,
  `id_evaluacionW` int(11) NOT NULL,
  `item1w` tinyint(3) UNSIGNED NOT NULL,
  `item2w` tinyint(3) UNSIGNED NOT NULL,
  `item3w` tinyint(3) UNSIGNED NOT NULL,
  `item4w` tinyint(3) UNSIGNED NOT NULL,
  `item5w` tinyint(3) UNSIGNED NOT NULL,
  `item6w` tinyint(3) UNSIGNED NOT NULL,
  `item7w` tinyint(3) UNSIGNED NOT NULL,
  `item8w` tinyint(3) UNSIGNED NOT NULL,
  `item9w` tinyint(3) UNSIGNED NOT NULL,
  `item10w` tinyint(3) UNSIGNED NOT NULL,
  `item11w` tinyint(3) UNSIGNED NOT NULL,
  `item12w` tinyint(3) UNSIGNED NOT NULL,
  `PuntajeBruto` tinyint(3) UNSIGNED NOT NULL,
  `PorcentajeLimitacion` decimal(5,2) UNSIGNED NOT NULL,
  `NivelLimitacion` enum('Ninguna','Leve','Moderada','Severa','Extrema') NOT NULL
) ;

--
-- Volcado de datos para la tabla `whodas`
--

INSERT INTO `whodas` (`ID_WHODAS`, `id_evaluacionW`, `item1w`, `item2w`, `item3w`, `item4w`, `item5w`, `item6w`, `item7w`, `item8w`, `item9w`, `item10w`, `item11w`, `item12w`, `PuntajeBruto`, `PorcentajeLimitacion`, `NivelLimitacion`) VALUES
(1, 3, 1, 2, 1, 1, 3, 2, 1, 1, 2, 4, 1, 1, 20, 25.50, 'Leve'),
(2, 6, 2, 1, 2, 3, 2, 1, 2, 2, 1, 2, 1, 2, 21, 18.75, 'Leve'),
(3, 10, 2, 3, 3, 3, 1, 5, 4, 2, 3, 1, 1, 1, 29, 35.42, 'Moderada'),
(4, 36, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 12, 0.00, 'Ninguna'),
(5, 37, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 13, 2.08, 'Ninguna'),
(6, 38, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 14, 4.17, 'Leve'),
(7, 39, 2, 2, 2, 1, 1, 1, 1, 1, 1, 4, 4, 3, 23, 22.92, 'Leve'),
(8, 40, 3, 2, 1, 3, 1, 3, 2, 3, 1, 3, 1, 1, 24, 25.00, 'Moderada'),
(9, 41, 5, 2, 2, 5, 2, 5, 3, 2, 5, 2, 1, 1, 35, 47.92, 'Moderada'),
(10, 42, 5, 5, 1, 1, 5, 1, 5, 5, 3, 2, 1, 2, 36, 50.00, 'Severa'),
(11, 43, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 2, 57, 93.75, 'Severa'),
(12, 44, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 3, 58, 95.83, 'Extrema'),
(13, 45, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 60, 100.00, 'Extrema'),
(14, 47, 1, 5, 3, 2, 1, 1, 4, 2, 2, 1, 2, 3, 27, 31.25, 'Moderada'),
(15, 50, 1, 3, 2, 2, 3, 1, 2, 1, 2, 3, 1, 3, 24, 25.00, 'Moderada'),
(16, 51, 2, 2, 2, 1, 3, 1, 2, 2, 1, 3, 1, 2, 22, 20.83, 'Leve'),
(17, 53, 1, 2, 2, 1, 3, 2, 3, 1, 1, 2, 1, 1, 20, 16.67, 'Leve');

-- --------------------------------------------------------

--
-- Estructura para la vista `vw_informe_completo`
--
DROP TABLE IF EXISTS `vw_informe_completo`;

DROP VIEW IF EXISTS `vw_informe_completo`;
CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `vw_informe_completo`  AS SELECT `eg`.`ID_Evaluacion` AS `ID_Evaluacion`, `eg`.`Fecha_hora` AS `Fecha_hora`, `eg`.`ContextoInstitucional` AS `ContextoInstitucional`, `eg`.`Observaciones` AS `Observaciones`, `ev`.`ID_Evaluador` AS `ID_Evaluador`, `ev`.`Nombre` AS `Nombre_Evaluador`, `p`.`ID_Paciente` AS `ID_Paciente`, `p`.`RUT` AS `RUT`, `p`.`Nombre` AS `Nombre_Paciente`, `p`.`Fecha_Nacimiento` AS `Fecha_Nacimiento`, `p`.`Sexo` AS `Sexo`, `phq`.`PuntajeTotal_PHQ9` AS `PuntajeTotal_PHQ9`, `phq`.`NivelSeveridad` AS `Nivel_PHQ9`, `phq`.`item9p` AS `item9p`, `phq`.`AlertaAutolesiva` AS `AlertaAutolesiva`, `gad`.`PuntajeTotal_GAD7` AS `PuntajeTotal_GAD7`, `gad`.`NivelAnsiedad` AS `Nivel_GAD7`, `asrs`.`AciertosUmbral` AS `Puntaje_ASRS`, `asrs`.`ResultadoTamizaje` AS `Resultado_ASRS`, `who`.`PuntajeBruto` AS `PuntajeBruto_WHODAS`, `who`.`PorcentajeLimitacion` AS `Porcentaje_WHODAS`, `who`.`NivelLimitacion` AS `Nivel_WHODAS` FROM ((((((`evaluaciongeneral` `eg` join `paciente` `p` on(`eg`.`id_paciente` = `p`.`ID_Paciente`)) join `evaluador` `ev` on(`eg`.`id_evaluador` = `ev`.`ID_Evaluador`)) left join `phq9` `phq` on(`eg`.`ID_Evaluacion` = `phq`.`id_evaluacionP`)) left join `gad7` `gad` on(`eg`.`ID_Evaluacion` = `gad`.`id_evaluacionG`)) left join `asrs` on(`eg`.`ID_Evaluacion` = `asrs`.`id_evaluacionA`)) left join `whodas` `who` on(`eg`.`ID_Evaluacion` = `who`.`id_evaluacionW`)) ;

--
-- Índices para tablas volcadas
--

--
-- Indices de la tabla `asrs`
--
ALTER TABLE `asrs`
  ADD PRIMARY KEY (`ID_ASRS`),
  ADD KEY `id_evaluacionA` (`id_evaluacionA`);

--
-- Indices de la tabla `evaluaciongeneral`
--
ALTER TABLE `evaluaciongeneral`
  ADD PRIMARY KEY (`ID_Evaluacion`),
  ADD KEY `id_paciente` (`id_paciente`),
  ADD KEY `id_evaluador` (`id_evaluador`);

--
-- Indices de la tabla `evaluador`
--
ALTER TABLE `evaluador`
  ADD PRIMARY KEY (`ID_Evaluador`),
  ADD UNIQUE KEY `Correo` (`Correo`);

--
-- Indices de la tabla `gad7`
--
ALTER TABLE `gad7`
  ADD PRIMARY KEY (`ID_GAD7`),
  ADD KEY `id_evaluacionG` (`id_evaluacionG`);

--
-- Indices de la tabla `idempotenciaevaluaciones`
--
ALTER TABLE `idempotenciaevaluaciones`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_evaluador_key` (`id_evaluador`,`idempotency_key`);

--
-- Indices de la tabla `paciente`
--
ALTER TABLE `paciente`
  ADD PRIMARY KEY (`ID_Paciente`),
  ADD UNIQUE KEY `RUT` (`RUT`),
  ADD UNIQUE KEY `Codigo_Paciente` (`Codigo_Paciente`);

--
-- Indices de la tabla `phq9`
--
ALTER TABLE `phq9`
  ADD PRIMARY KEY (`ID_PHQ9`),
  ADD KEY `id_evaluacionP` (`id_evaluacionP`);

--
-- Indices de la tabla `whodas`
--
ALTER TABLE `whodas`
  ADD PRIMARY KEY (`ID_WHODAS`),
  ADD KEY `id_evaluacionW` (`id_evaluacionW`);

--
-- AUTO_INCREMENT de las tablas volcadas
--

--
-- AUTO_INCREMENT de la tabla `asrs`
--
ALTER TABLE `asrs`
  MODIFY `ID_ASRS` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de la tabla `evaluaciongeneral`
--
ALTER TABLE `evaluaciongeneral`
  MODIFY `ID_Evaluacion` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=54;

--
-- AUTO_INCREMENT de la tabla `evaluador`
--
ALTER TABLE `evaluador`
  MODIFY `ID_Evaluador` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT de la tabla `gad7`
--
ALTER TABLE `gad7`
  MODIFY `ID_GAD7` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de la tabla `idempotenciaevaluaciones`
--
ALTER TABLE `idempotenciaevaluaciones`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=45;

--
-- AUTO_INCREMENT de la tabla `paciente`
--
ALTER TABLE `paciente`
  MODIFY `ID_Paciente` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT de la tabla `phq9`
--
ALTER TABLE `phq9`
  MODIFY `ID_PHQ9` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de la tabla `whodas`
--
ALTER TABLE `whodas`
  MODIFY `ID_WHODAS` int(11) NOT NULL AUTO_INCREMENT;

--
-- Restricciones para tablas volcadas
--

--
-- Filtros para la tabla `asrs`
--
ALTER TABLE `asrs`
  ADD CONSTRAINT `asrs_ibfk_1` FOREIGN KEY (`id_evaluacionA`) REFERENCES `evaluaciongeneral` (`ID_Evaluacion`);

--
-- Filtros para la tabla `evaluaciongeneral`
--
ALTER TABLE `evaluaciongeneral`
  ADD CONSTRAINT `evaluaciongeneral_ibfk_1` FOREIGN KEY (`id_paciente`) REFERENCES `paciente` (`ID_Paciente`),
  ADD CONSTRAINT `evaluaciongeneral_ibfk_2` FOREIGN KEY (`id_evaluador`) REFERENCES `evaluador` (`ID_Evaluador`);

--
-- Filtros para la tabla `gad7`
--
ALTER TABLE `gad7`
  ADD CONSTRAINT `gad7_ibfk_1` FOREIGN KEY (`id_evaluacionG`) REFERENCES `evaluaciongeneral` (`ID_Evaluacion`);

--
-- Filtros para la tabla `phq9`
--
ALTER TABLE `phq9`
  ADD CONSTRAINT `phq9_ibfk_1` FOREIGN KEY (`id_evaluacionP`) REFERENCES `evaluaciongeneral` (`ID_Evaluacion`);

--
-- Filtros para la tabla `whodas`
--
ALTER TABLE `whodas`
  ADD CONSTRAINT `whodas_ibfk_1` FOREIGN KEY (`id_evaluacionW`) REFERENCES `evaluaciongeneral` (`ID_Evaluacion`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
