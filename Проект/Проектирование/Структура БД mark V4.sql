/*******************************************************************************
    MARK — полный скрипт развёртывания БД (финальная версия, 1,5 млрд кодов)
*******************************************************************************/

USE [master];
GO

IF DB_ID('MarkDB') IS NOT NULL
BEGIN
    ALTER DATABASE [MarkDB] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [MarkDB];
END;
GO

CREATE DATABASE [MarkDB];
GO
USE [MarkDB];
GO

/*==============================================================================
    1. DimMonth — справочник месяцев
==============================================================================*/
CREATE TABLE [dbo].[DimMonth](
    [MonthId]   TINYINT     NOT NULL,
    [MonthDate] DATE        NOT NULL,
    [Year]      SMALLINT    NOT NULL,
    [Month]     TINYINT     NOT NULL,
    CONSTRAINT [PK_DimMonth] PRIMARY KEY CLUSTERED ([MonthId] ASC),
    CONSTRAINT [UC_DimMonth_MonthDate] UNIQUE NONCLUSTERED ([MonthDate] ASC)
);
GO

;WITH Numbers AS (
    SELECT TOP (240) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS n
    FROM master..spt_values a CROSS JOIN master..spt_values b
)
INSERT INTO dbo.DimMonth (MonthId, MonthDate, [Year], [Month])
SELECT CAST(n + 1 AS TINYINT),
       DATEADD(MONTH, n, '2026-11-01'),
       YEAR(DATEADD(MONTH, n, '2026-11-01')),
       MONTH(DATEADD(MONTH, n, '2026-11-01'))
FROM Numbers;
GO

/*==============================================================================
    2. Партиционирование по MonthId
==============================================================================*/
DECLARE @maxMonthId INT = (SELECT MAX(MonthId) FROM dbo.DimMonth);
DECLARE @sql NVARCHAR(MAX) = N'';
SELECT @sql = @sql + CASE WHEN @sql = N'' THEN N'' ELSE N',' END + CAST(n AS NVARCHAR(10))
FROM (SELECT ROW_NUMBER() OVER (ORDER BY MonthId) + 1 AS n FROM dbo.DimMonth) t
WHERE n <= @maxMonthId + 1;
SET @sql = N'CREATE PARTITION FUNCTION [PF_Mark_Month] (TINYINT) AS RANGE RIGHT FOR VALUES (' + @sql + N');';
EXEC sp_executesql @sql;
GO

CREATE PARTITION SCHEME [PS_Mark_Month] AS PARTITION [PF_Mark_Month] ALL TO ([PRIMARY]);
GO

/*==============================================================================
    3. DimStatusGISMT — справочник статусов ГИС МТ
==============================================================================*/
CREATE TABLE [dbo].[DimStatusGISMT](
    [StatusId]    TINYINT       NOT NULL,
    [StatusName]  VARCHAR(50)   NOT NULL,
    [Description] NVARCHAR(200) NULL,
    CONSTRAINT [PK_DimStatusGISMT] PRIMARY KEY CLUSTERED ([StatusId] ASC)
);
GO

INSERT INTO dbo.DimStatusGISMT VALUES
    (0, 'UNKNOWN',    N'Неизвестный статус'),
    (1, 'INTRODUCED', N'Введён в оборот'),
    (2, 'WITHDRAWN',  N'Выведен из оборота'),
    (3, 'PRINTED',    N'Напечатан');
GO

/*==============================================================================
    4. DimStatusCalisto — справочник статусов внутренней системы
==============================================================================*/
CREATE TABLE [dbo].[DimStatusCalisto](
    [StatusId]    SMALLINT      NOT NULL,
    [StatusName]  VARCHAR(50)   NOT NULL,
    [Description] NVARCHAR(200) NULL,
    CONSTRAINT [PK_DimStatusCalisto] PRIMARY KEY CLUSTERED ([StatusId] ASC)
);
GO

INSERT INTO dbo.DimStatusCalisto VALUES
    (-102, 'ERR_102',    N'Ошибка -102'),
    (-3,   'ERR_3',      N'Ошибка -3'),
    (-1,   'ERR_1',      N'Ошибка -1'),
    (0,    'UNKNOWN',    N'Неизвестно'),
    (1,    'OK',         N'OK'),
    (2,    'PRINTED',    N'Напечатан'),
    (4,    'AGGREGATED', N'Агрегирован'),
    (10,   'SHIPPED',    N'Отгружен'),
    (22,   'RECEIVED',   N'Принят'),
    (31,   'WITHDRAWN',  N'Выведен'),
    (222,  'OTHER',      N'Прочее');
GO

/*==============================================================================
    5. Owners — владельцы
==============================================================================*/
CREATE TABLE [dbo].[Owners](
    [OwnerId]    SMALLINT      NOT NULL IDENTITY(1,1),
    [Inn]        NVARCHAR(20)  NULL,
    [OwnerName]  NVARCHAR(200) NULL,
    CONSTRAINT [PK_Owners] PRIMARY KEY CLUSTERED ([OwnerId] ASC)
);
GO

/*==============================================================================
    6. ntins — справочник GTIN
==============================================================================*/
CREATE TABLE [dbo].[ntins](
    [id]    INT          NOT NULL IDENTITY(1,1),
    [ntin]  VARCHAR(20)  NOT NULL,
    [level] SMALLINT     NOT NULL,
    CONSTRAINT [PK_ntins] PRIMARY KEY CLUSTERED ([id] ASC),
    CONSTRAINT [UC_ntins_ntin] UNIQUE NONCLUSTERED ([ntin] ASC)
);
GO

/*==============================================================================
    7. WorkOrder — заказы
==============================================================================*/
CREATE TABLE [dbo].[WorkOrder](
    [Id]                   INT           NOT NULL IDENTITY(1,1),
    [WorkOrder]            VARCHAR(30)   NOT NULL,
    [LineId]               INT           NOT NULL,
    [Artikle]              VARCHAR(20)   NOT NULL,
    [QuantityT_Calisto]    INT           NULL,
    [Lot]                  VARCHAR(30)   NOT NULL,
    [Expiry]               DATE          NOT NULL,
    [Manufactured]         DATE          NOT NULL,
    [ExpiryWMS]            DATE          NOT NULL,
    [ManufacturedWMS]      DATE          NOT NULL,
    [ProductDescription]   NVARCHAR(250) NULL,
    [zakaz_WMS]            VARCHAR(30)   NULL,
    [status]               NVARCHAR(100) NULL,
    CONSTRAINT [PK_WorkOrder] PRIMARY KEY CLUSTERED ([Id] ASC),
    CONSTRAINT [UC_WorkOrder_WorkOrder] UNIQUE NONCLUSTERED ([WorkOrder] ASC)
);
GO

/*==============================================================================
    8. Kitu — паллеты (без партиционирования)
    SSCC: 00 + Ext(1..9) + PlantCode(9) + Counter(7) + Check(1)
    Храним Ext + Counter; PlantCode — константа предприятия, Check — вычисляется.
==============================================================================*/
CREATE TABLE [dbo].[Kitu](
    [Kitu_id]                    INT           NOT NULL IDENTITY(1,1),
    [KituExt]                    TINYINT       NOT NULL,   -- код расширения SSCC (1–9)
    [KituCounter]                INT           NOT NULL,   -- счётчик паллеты (7 цифр)
    [NtinKitu_id]                INT           NULL,       -- FK → ntins(id), уровень 400
    [KituStatusCalisto]          SMALLINT      NULL,
    [KituStatusGISMT]            TINYINT       NULL,
    [OwnerId]                    SMALLINT      NULL,
    [Workorder_Id]               INT           NULL,
    [CountKigu_in_KituCalisto]   SMALLINT      NULL,       -- до 2000 KIGU
    [CountKigu_in_KituGISMT]     SMALLINT      NULL,       -- до 2000 KIGU
    [last_update]                DATETIME      NULL,
    CONSTRAINT [PK_Kitu] PRIMARY KEY CLUSTERED ([Kitu_id] ASC),
    CONSTRAINT [UC_Kitu_Ext_Counter]   UNIQUE NONCLUSTERED ([KituExt] ASC, [KituCounter] ASC),
    CONSTRAINT [CK_Kitu_Ext]           CHECK ([KituExt] BETWEEN 1 AND 9),
    CONSTRAINT [CK_Kitu_Counter]       CHECK ([KituCounter] BETWEEN 0 AND 9999999),
    CONSTRAINT [FK_Kitu_StatusGISMT]   FOREIGN KEY ([KituStatusGISMT])   REFERENCES [dbo].[DimStatusGISMT]([StatusId]),
    CONSTRAINT [FK_Kitu_StatusCalisto] FOREIGN KEY ([KituStatusCalisto]) REFERENCES [dbo].[DimStatusCalisto]([StatusId]),
    CONSTRAINT [FK_Kitu_Owner]         FOREIGN KEY ([OwnerId])           REFERENCES [dbo].[Owners]([OwnerId]),
    CONSTRAINT [FK_Kitu_WorkOrder]     FOREIGN KEY ([Workorder_Id])      REFERENCES [dbo].[WorkOrder]([Id]),
    CONSTRAINT [FK_Kitu_NtinKitu]      FOREIGN KEY ([NtinKitu_id])       REFERENCES [dbo].[ntins]([id])
)
WITH (DATA_COMPRESSION = PAGE);
GO

/*==============================================================================
    9. Serial — КИ + KIGU (партиционирована по MonthId)
==============================================================================*/
CREATE TABLE [dbo].[Serial](
    [MonthId]                    TINYINT       NOT NULL,
    [NtinKi_id]                  INT           NOT NULL,
    [NtinKigu_id]                INT           NULL,
    [CodKIi]                     VARCHAR(20)   NOT NULL,
    [CodKigu]                    VARCHAR(20)   NULL,
    [Sequence]                   BIGINT        NULL,
    [KiguStatusCalisto]          SMALLINT      NULL,
    [KiguStatusGISMT]            TINYINT       NULL,
    [KiStatusCalisto]            SMALLINT      NULL,
    [KiStatusGISMT]              TINYINT       NULL,
    [CountKi_in_KiguCalisto]     TINYINT       NULL,
    [CountKi_in_KiguGISMT]       TINYINT       NULL,
    [OwnerId]                    SMALLINT      NULL,
    [Kitu_id]                    INT           NULL,
    [Workorder_Id]               INT           NULL,
    [KiExpiry]                   DATE          NULL,
    [KiProd_date]                DATE          NOT NULL,
    [last_update]                DATETIME      NULL,
    CONSTRAINT [PK_Serial] PRIMARY KEY CLUSTERED 
    (
        [MonthId] ASC, [NtinKi_id] ASC, [CodKIi] ASC
    )
    WITH (DATA_COMPRESSION = PAGE)
    ON [PS_Mark_Month]([MonthId]),
    CONSTRAINT [FK_Serial_Month]            FOREIGN KEY ([MonthId])      REFERENCES [dbo].[DimMonth]([MonthId]),
    CONSTRAINT [FK_Serial_NtinKi]           FOREIGN KEY ([NtinKi_id])    REFERENCES [dbo].[ntins]([id]),
    CONSTRAINT [FK_Serial_NtinKigu]         FOREIGN KEY ([NtinKigu_id])  REFERENCES [dbo].[ntins]([id]),
    CONSTRAINT [FK_Serial_WorkOrder]        FOREIGN KEY ([Workorder_Id]) REFERENCES [dbo].[WorkOrder]([Id]),
    CONSTRAINT [FK_Serial_Kitu]             FOREIGN KEY ([Kitu_id])      REFERENCES [dbo].[Kitu]([Kitu_id]),
    CONSTRAINT [FK_Serial_Owner]            FOREIGN KEY ([OwnerId])      REFERENCES [dbo].[Owners]([OwnerId]),
    CONSTRAINT [FK_Serial_KiStatus]         FOREIGN KEY ([KiStatusGISMT])   REFERENCES [dbo].[DimStatusGISMT]([StatusId]),
    CONSTRAINT [FK_Serial_KiguStatus]       FOREIGN KEY ([KiguStatusGISMT]) REFERENCES [dbo].[DimStatusGISMT]([StatusId]),
    CONSTRAINT [FK_Serial_KiStatusCalisto]  FOREIGN KEY ([KiStatusCalisto])   REFERENCES [dbo].[DimStatusCalisto]([StatusId]),
    CONSTRAINT [FK_Serial_KiguStatusCalisto]FOREIGN KEY ([KiguStatusCalisto]) REFERENCES [dbo].[DimStatusCalisto]([StatusId])
);
GO

/*==============================================================================
    10. Documents — обработанные документы
==============================================================================*/
CREATE TABLE [dbo].[Documents](
    [DocId]            INT           NOT NULL IDENTITY(1,1),
    [DocName]          NVARCHAR(500) NOT NULL,       -- имя файла на FTP
    [ProcessResult]    NVARCHAR(20)  NOT NULL,       -- 'OK' / 'ERROR'
    [DescriptionError] NVARCHAR(MAX) NULL,           -- подробности ошибки
    [Workorder_Id]     INT           NULL,
    [creat_date]       DATETIME      NOT NULL CONSTRAINT [DF_Documents_creat_date] DEFAULT (GETDATE()),
    CONSTRAINT [PK_Documents] PRIMARY KEY CLUSTERED ([DocId] ASC),
    CONSTRAINT [FK_Documents_WorkOrder] FOREIGN KEY ([Workorder_Id]) REFERENCES [dbo].[WorkOrder]([Id])
);
GO

/*==============================================================================
    11. Индексы
==============================================================================*/

-- Основной индекс под заказ (покрывает vw_WorkOrder_Summary_ForWMS и vw_Kigu_Mismatch)
CREATE NONCLUSTERED INDEX [IX_Serial_Workorder]
ON [dbo].[Serial] ([Workorder_Id] ASC, [MonthId] ASC)
INCLUDE (
    [NtinKi_id],
    [CodKIi],
    [CodKigu],
    [Kitu_id],
    [KiStatusGISMT],
    [KiguStatusCalisto],
    [KiguStatusGISMT],
    [CountKi_in_KiguCalisto],
    [CountKi_in_KiguGISMT]
)
WHERE [Workorder_Id] IS NOT NULL
WITH (DATA_COMPRESSION = PAGE)
ON [PS_Mark_Month]([MonthId]);
GO

-- Фильтрованный индекс для опроса ГИС МТ (глобально, не по заказу)
CREATE NONCLUSTERED INDEX [IX_Serial_Unsent]
ON [dbo].[Serial] ([MonthId] ASC, [NtinKi_id] ASC)
INCLUDE ([CodKIi], [CodKigu], [Kitu_id], [KiStatusCalisto])
WHERE [KiStatusGISMT] IS NULL
WITH (DATA_COMPRESSION = PAGE)
ON [PS_Mark_Month]([MonthId]);
GO

-- Поиск по CodKigu
CREATE NONCLUSTERED INDEX [IX_Serial_Kigu]
ON [dbo].[Serial] ([MonthId] ASC, [CodKigu] ASC)
INCLUDE ([CodKIi], [NtinKigu_id], [Kitu_id], [KiguStatusGISMT])
WHERE [CodKigu] IS NOT NULL
WITH (DATA_COMPRESSION = PAGE)
ON [PS_Mark_Month]([MonthId]);
GO

-- Поиск по Sequence (интеграция с MES)
CREATE NONCLUSTERED INDEX [IX_Serial_Sequence]
ON [dbo].[Serial] ([Sequence] ASC)
INCLUDE ([Workorder_Id], [CodKIi], [NtinKi_id], [KiProd_date])
WHERE [Sequence] IS NOT NULL
WITH (DATA_COMPRESSION = PAGE)
ON [PS_Mark_Month]([MonthId]);
GO

-- Поиск Kitu по заказу + счётчики
CREATE NONCLUSTERED INDEX [IX_Kitu_Workorder]
ON [dbo].[Kitu] ([Workorder_Id] ASC)
INCLUDE ([Kitu_id], [KituExt], [KituCounter], [KituStatusGISMT], [CountKigu_in_KituCalisto], [CountKigu_in_KituGISMT])
WHERE [Workorder_Id] IS NOT NULL
WITH (DATA_COMPRESSION = PAGE);
GO

/*==============================================================================
    12. Процедура архивации старого месяца (только Serial)
==============================================================================*/
CREATE OR ALTER PROCEDURE [dbo].[sp_ArchiveMonth]
    @MonthId TINYINT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.DimMonth WHERE MonthId = @MonthId)
    BEGIN
        RAISERROR('MonthId %d не найден в DimMonth.', 16, 1, @MonthId);
        RETURN;
    END;

    IF OBJECT_ID('dbo.Serial_Archive') IS NULL
    BEGIN
        SELECT TOP 0 * INTO dbo.Serial_Archive FROM dbo.Serial;
        ALTER TABLE dbo.Serial_Archive 
            ADD CONSTRAINT PK_Serial_Archive PRIMARY KEY CLUSTERED (MonthId, NtinKi_id, CodKIi);
    END;

    ALTER TABLE dbo.Serial SWITCH PARTITION $PARTITION.PF_Mark_Month(@MonthId) 
        TO dbo.Serial_Archive PARTITION $PARTITION.PF_Mark_Month(@MonthId);

    TRUNCATE TABLE dbo.Serial_Archive;

    PRINT 'Месяц ' + CAST(@MonthId AS VARCHAR(3)) + ' архивирован (Serial).';
END
GO

/*==============================================================================
    13. Представление: сводка по заказам для WMS
==============================================================================*/
CREATE OR ALTER VIEW [dbo].[vw_WorkOrder_Summary_ForWMS]
AS
SELECT 
    w.Id                                    AS WorkorderId,
    w.WorkOrder                             AS WorkOrderName,
    w.LineId,
    w.Artikle,
    w.Lot,
    w.ProductDescription,
    w.Status,
    w.QuantityT_Calisto                     AS PlanQty,
    ISNULL(agg.QtyWms, 0)                   AS FactQtyWms,
    ISNULL(agg.QtyWms, 0) - ISNULL(w.QuantityT_Calisto, 0)  AS QtyDiff,
    CASE 
        WHEN ISNULL(agg.QtyWms, 0) = ISNULL(w.QuantityT_Calisto, 0) THEN 'OK'
        WHEN ISNULL(agg.QtyWms, 0) < ISNULL(w.QuantityT_Calisto, 0) THEN 'SHORTAGE'
        ELSE 'EXCESS'
    END                                     AS QtyDiffStatus,
    ISNULL(agg.QtyIntroduced, 0)            AS QtyGismtIntroduced,
    ISNULL(agg.QtyOther, 0)                 AS QtyGismtOther,
    w.Expiry,
    w.ExpiryWMS,
    CASE WHEN w.Expiry <> w.ExpiryWMS THEN 1 ELSE 0 END        AS ExpiryMismatch,
    w.Manufactured,
    w.ManufacturedWMS,
    CASE WHEN w.Manufactured <> w.ManufacturedWMS THEN 1 ELSE 0 END AS ManufacturedMismatch
FROM dbo.WorkOrder w
LEFT JOIN (
    SELECT 
        s.Workorder_Id,
        COUNT(*) AS QtyWms,
        SUM(CASE WHEN s.KiStatusGISMT = 1 THEN 1 ELSE 0 END) AS QtyIntroduced,
        SUM(CASE WHEN s.KiStatusGISMT <> 1 OR s.KiStatusGISMT IS NULL THEN 1 ELSE 0 END) AS QtyOther
    FROM dbo.Serial s
    WHERE s.Workorder_Id IS NOT NULL
    GROUP BY s.Workorder_Id
) agg ON agg.Workorder_Id = w.Id;
GO

/*==============================================================================
    14. Представление: битые упаковки (KIGU)
==============================================================================*/
CREATE OR ALTER VIEW [dbo].[vw_Kigu_Mismatch]
AS
SELECT DISTINCT
    s.Workorder_Id,
    s.CodKigu,
    s.NtinKigu_id,
    s.Kitu_id,
    s.KiguStatusCalisto,
    s.KiguStatusGISMT,
    s.CountKi_in_KiguCalisto,
    s.CountKi_in_KiguGISMT
FROM dbo.Serial s
WHERE s.CodKigu IS NOT NULL
  AND s.CountKi_in_KiguCalisto <> s.CountKi_in_KiguGISMT;
GO

/*==============================================================================
    15. Представление: битые паллеты (KITU)
==============================================================================*/
CREATE OR ALTER VIEW [dbo].[vw_Kitu_Mismatch]
AS
SELECT 
    k.Kitu_id,
    k.Workorder_Id,
    k.KituExt,
    k.KituCounter,
    k.KituStatusCalisto,
    k.KituStatusGISMT,
    k.CountKigu_in_KituCalisto,
    k.CountKigu_in_KituGISMT
FROM dbo.Kitu k
WHERE k.CountKigu_in_KituCalisto <> k.CountKigu_in_KituGISMT;
GO

/*==============================================================================
    16. Проверка
==============================================================================*/
PRINT '--- Таблицы ---';
SELECT name FROM sys.tables ORDER BY name;

PRINT '--- Представления ---';
SELECT name FROM sys.views ORDER BY name;

PRINT '--- Партиции Serial ---';
SELECT COUNT(*) AS PartitionCount 
FROM sys.partitions 
WHERE object_id = OBJECT_ID('dbo.Serial') AND index_id IN (0, 1);
GO