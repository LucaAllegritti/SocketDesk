-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Creato il: Dic 03, 2026 alle 12:00
-- Versione del server: 10.4.32-MariaDB
-- Versione PHP: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `db_socketdesk`
--
CREATE DATABASE IF NOT EXISTS `db_socketdesk` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE `db_socketdesk`;

-- --------------------------------------------------------

--
-- Struttura della tabella `destinatari_messaggi`
--

DROP TABLE IF EXISTS `destinatari_messaggi`;
CREATE TABLE IF NOT EXISTS `destinatari_messaggi` (
  `ID_Messaggio` int(11) NOT NULL,
  `ID_Destinatario` int(11) NOT NULL,
  `Letto` tinyint(1) NOT NULL DEFAULT 0,
  `Data_Ora_Lettura` datetime DEFAULT NULL,
  PRIMARY KEY (`ID_Messaggio`,`ID_Destinatario`),
  KEY `ID_Destinatario` (`ID_Destinatario`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Struttura della tabella `messaggi`
--

DROP TABLE IF EXISTS `messaggi`;
CREATE TABLE IF NOT EXISTS `messaggi` (
  `ID_Messaggio` int(11) NOT NULL AUTO_INCREMENT,
  `ID_Mittente` int(11) NOT NULL,
  `Oggetto` varchar(150) NOT NULL,
  `Corpo` text NOT NULL,
  `Data_Ora_Invio` datetime NOT NULL,
  PRIMARY KEY (`ID_Messaggio`),
  KEY `ID_Mittente` (`ID_Mittente`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Struttura della tabella `utenti`
--

DROP TABLE IF EXISTS `utenti`;
CREATE TABLE IF NOT EXISTS `utenti` (
  `ID_Utente` int(11) NOT NULL AUTO_INCREMENT,
  `Nome` varchar(50) NOT NULL,
  `Cognome` varchar(50) NOT NULL,
  `Email_Aziendale` varchar(150) NOT NULL,
  `Password` varchar(255) NOT NULL,
  `Reparto` varchar(50) DEFAULT NULL,
  `Attivo` tinyint(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`ID_Utente`),
  UNIQUE KEY `Email_Aziendale` (`Email_Aziendale`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Limiti per le tabelle scaricate
--

--
-- Limiti per la tabella `destinatari_messaggi`
--
ALTER TABLE `destinatari_messaggi`
  ADD CONSTRAINT `destinatari_messaggi_ibfk_1` FOREIGN KEY (`ID_Messaggio`) REFERENCES `messaggi` (`ID_Messaggio`),
  ADD CONSTRAINT `destinatari_messaggi_ibfk_2` FOREIGN KEY (`ID_Destinatario`) REFERENCES `utenti` (`ID_Utente`);

--
-- Limiti per la tabella `messaggi`
--
ALTER TABLE `messaggi`
  ADD CONSTRAINT `messaggi_ibfk_1` FOREIGN KEY (`ID_Mittente`) REFERENCES `utenti` (`ID_Utente`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
