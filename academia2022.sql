academia.sql
USE Academia2022;
GO

-----------------------------------------------------
-- 1) CREACIÓN DE VISTAS (con SCHEMABINDING)
-----------------------------------------------------

-- Vista 1: Cantidad de alumnos por carrera
CREATE VIEW Academico.vw_AlumnosPorCarrera
WITH SCHEMABINDING
AS
SELECT 
    c.CarreraNombre,
    COUNT(a.AlumnoID) AS CantidadAlumnos
FROM Academico.Carreras c
LEFT JOIN Academico.Alumnos a
    ON c.CarreraID = a.CarreraID
GROUP BY c.CarreraNombre;
GO

-- Vista 2: Cantidad de cursos por alumno (PIVOT)
CREATE VIEW Academico.vw_CursosPorAlumno
AS
SELECT 
    a.AlumnoNombre,
    COUNT(m.CursoID) AS CursosInscritos
FROM Academico.Alumnos a
LEFT JOIN Academico.Matriculas m
    ON a.AlumnoID = m.AlumnoID
GROUP BY a.AlumnoNombre;
GO


-----------------------------------------------------
-- 2) ROW LEVEL SECURITY (RLS)
-----------------------------------------------------

CREATE SCHEMA Seguridad;
GO

-- Tabla para mapear usuario con alumno
CREATE TABLE Seguridad.Usuarios(
    UsuarioLogin NVARCHAR(100) PRIMARY KEY,
    AlumnoID INT NOT NULL
);
GO

-- Función que limita los datos por usuario conectado
CREATE FUNCTION Seguridad.fn_RLS_Alumno()
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN SELECT 1 AS Permitido
WHERE EXISTS (
    SELECT 1 FROM Seguridad.Usuarios u
    WHERE u.UsuarioLogin = SUSER_SNAME()
);
GO

-- Política de seguridad aplicada a Alumnos
CREATE SECURITY POLICY Seguridad.Policy_Alumnos
ADD FILTER PREDICATE Seguridad.fn_RLS_Alumno() 
ON Academico.Alumnos,
ADD FILTER PREDICATE Seguridad.fn_RLS_Alumno() 
ON Academico.Matriculas;
GO


-----------------------------------------------------
-- 3) ROLES Y PERMISOS
-----------------------------------------------------

CREATE ROLE AppReader;
CREATE ROLE AppWriter;
CREATE ROLE AuditorDB;
GO

GRANT SELECT ON SCHEMA::Academico TO AppReader;
GRANT INSERT, UPDATE, DELETE ON SCHEMA::Academico TO AppWriter;
GRANT SELECT ON Seguridad.Usuarios TO AuditorDB;
GO


-----------------------------------------------------
-- 4) SISTEMA DE AUDITORÍA
-----------------------------------------------------

CREATE TABLE Seguridad.AuditoriaAccesos(
    Id INT IDENTITY PRIMARY KEY,
    Usuario NVARCHAR(100),
    Fecha DATETIME DEFAULT GETDATE(),
    Evento NVARCHAR(50)
);
GO

-- Trigger para registrar acciones de inserción en matrículas
CREATE TRIGGER Seguridad.tr_Matriculas_Log
ON Academico.Matriculas
AFTER INSERT, DELETE
AS
BEGIN
    INSERT INTO Seguridad.AuditoriaAccesos(Usuario, Evento)
    VALUES (SUSER_SNAME(), 'Cambio en Matrículas');
END;
GO


-----------------------------------------------------
-- 5) PROCEDIMIENTOS ALMACENADOS
-----------------------------------------------------

CREATE PROCEDURE sp_IniciarSesionAlumno
AS
INSERT INTO Seguridad.AuditoriaAccesos(Usuario, Evento)
VALUES(SUSER_SNAME(), 'Inicio Sesión');
GO

CREATE PROCEDURE sp_CerrarSesionAlumno
AS
INSERT INTO Seguridad.AuditoriaAccesos(Usuario, Evento)
VALUES(SUSER_SNAME(), 'Cierre Sesión');
GO


-----------------------------------------------------
-- 6) ESTRATEGIA DE BACKUP
-----------------------------------------------------

CREATE TABLE Seguridad.RegistroBackups(
    Id INT IDENTITY PRIMARY KEY,
    TipoBackup NVARCHAR(20),
    Fecha DATETIME DEFAULT GETDATE(),
    Ruta NVARCHAR(200)
);
GO

-- Simulación de backup (es solo para evidencias)
INSERT INTO Seguridad.RegistroBackups(TipoBackup, Ruta)
VALUES('FULL', 'C:\Backups\Academia2022_full.bak'),
      ('DIFERENCIAL', 'C:\Backups\Academia2022_diff.bak');
GO

