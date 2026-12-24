-- ============================================================
-- TP Noté : Analyse de Plans d'Exécution Oracle
-- M1 Informatique
-- Script 1 : Création des tables
-- ============================================================

-- Suppression des tables existantes
BEGIN
    FOR t IN (SELECT table_name FROM user_tables
              WHERE table_name IN ('ROLE', 'FILM', 'ACTEUR')) LOOP
        EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS PURGE';
    END LOOP;
END;
/

-- ============================================================
-- Table ACTEUR
-- ============================================================
CREATE TABLE ACTEUR (
    id_acteur   NUMBER(10) PRIMARY KEY,
    nom         VARCHAR2(100) NOT NULL,
    prenom      VARCHAR2(100),
    date_naissance DATE,
    nationalite VARCHAR2(50)
);

-- ============================================================
-- Table FILM
-- ============================================================
-- Version avec commentaire de taille variable (pour les tests)
-- Taille 1 : commentaire VARCHAR2(100)
-- Taille 2 : commentaire VARCHAR2(500)
-- Taille 3 : commentaire VARCHAR2(2000)

CREATE TABLE FILM (
    id_film     NUMBER(10) PRIMARY KEY,
    titre       VARCHAR2(200) NOT NULL,
    annee       NUMBER(4),
    genre       VARCHAR2(50),
    duree       NUMBER(5),
    commentaire VARCHAR2(500)  -- Modifier cette taille pour les tests
);

-- ============================================================
-- Table ROLE
-- ============================================================
CREATE TABLE ROLE (
    id_film     NUMBER(10) NOT NULL,
    id_acteur   NUMBER(10) NOT NULL,
    nom_role    VARCHAR2(100),
    CONSTRAINT pk_role PRIMARY KEY (id_film, id_acteur),
    CONSTRAINT fk_role_film FOREIGN KEY (id_film) REFERENCES FILM(id_film),
    CONSTRAINT fk_role_acteur FOREIGN KEY (id_acteur) REFERENCES ACTEUR(id_acteur)
);

-- ============================================================
-- Vérification de la structure
-- ============================================================
DESC ACTEUR;
DESC FILM;
DESC ROLE;
