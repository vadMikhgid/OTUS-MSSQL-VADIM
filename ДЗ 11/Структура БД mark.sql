/*******************************************************************************
    MARK — БД (версия под 1,5 млрд кодов)
*******************************************************************************/

USE [master];
GO

IF DB_ID('MARK') IS NOT NULL
BEGIN
    ALTER DATABASE [MARK] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [MARK];
END;
GO

CREATE DATABASE [MARK];
GO
USE [MARK];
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
    8. Kitu — паллеты
==============================================================================*/
CREATE TABLE [dbo].[Kitu](
    [Kitu_id]                    INT           NOT NULL IDENTITY(1,1),
    [KituExt]                    TINYINT       NOT NULL,
    [KituCounter]                INT           NOT NULL,
    [NtinKitu_id]                INT           NULL,
    [KituStatusCalisto]          SMALLINT      NULL,
    [KituStatusGISMT]            TINYINT       NULL,
    [OwnerId]                    SMALLINT      NULL,
    [Workorder_Id]               INT           NULL,
    [CountKigu_in_KituCalisto]   SMALLINT      NULL,
    [CountKigu_in_KituGISMT]     SMALLINT      NULL,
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
    9. Serial — КИ + KIGU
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
    WITH (DATA_COMPRESSION = PAGE),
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
    [DocName]          NVARCHAR(500) NOT NULL,
    [ProcessResult]    NVARCHAR(20)  NOT NULL,
    [DescriptionError] NVARCHAR(MAX) NULL,
    [Workorder_Id]     INT           NULL,
    [creat_date]       DATETIME      NOT NULL CONSTRAINT [DF_Documents_creat_date] DEFAULT (GETDATE()),
    CONSTRAINT [PK_Documents] PRIMARY KEY CLUSTERED ([DocId] ASC),
    CONSTRAINT [FK_Documents_WorkOrder] FOREIGN KEY ([Workorder_Id]) REFERENCES [dbo].[WorkOrder]([Id])
);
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