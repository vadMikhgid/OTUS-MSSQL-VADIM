-- ============================================================
-- MARK Database — DDL для импорта в ERD Editor
-- ============================================================

CREATE TABLE [dbo].[DimMonth](
    [MonthId]   TINYINT     NOT NULL,
    [MonthDate] DATE        NOT NULL,
    [Year]      SMALLINT    NOT NULL,
    [Month]     TINYINT     NOT NULL,
    CONSTRAINT [PK_DimMonth] PRIMARY KEY CLUSTERED ([MonthId] ASC),
    CONSTRAINT [UC_DimMonth_MonthDate] UNIQUE NONCLUSTERED ([MonthDate] ASC)
);

CREATE TABLE [dbo].[DimStatusGISMT](
    [StatusId]    TINYINT       NOT NULL,
    [StatusName]  VARCHAR(50)   NOT NULL,
    [Description] NVARCHAR(200) NULL,
    CONSTRAINT [PK_DimStatusGISMT] PRIMARY KEY CLUSTERED ([StatusId] ASC)
);

CREATE TABLE [dbo].[ntins](
    [id]    INT          NOT NULL IDENTITY(1,1),
    [ntin]  VARCHAR(20)  NOT NULL,
    [level] INT          NOT NULL,
    CONSTRAINT [PK_ntins] PRIMARY KEY CLUSTERED ([id] ASC),
    CONSTRAINT [UC_ntins_ntin] UNIQUE NONCLUSTERED ([ntin] ASC)
);

CREATE TABLE [dbo].[WorkOrder](
    [Id]                   INT           NOT NULL IDENTITY(1,1),
    [WorkOrder]            VARCHAR(30)   NOT NULL,
    [LineId]               INT           NOT NULL,
    [Artikle]              VARCHAR(20)   NOT NULL,
    [QuantityT_Calisto]    INT           NULL,
    [Lot]                  VARCHAR(30)   NOT NULL,
    [Expiry]               DATE          NOT NULL,
    [Manufactured]         DATE          NOT NULL,
    [ProductDescription]   NVARCHAR(250) NULL,
    [zakaz_WMS]            VARCHAR(30)   NULL,
    [qty_wms]              INT           NULL,
    [qty_gismt_INTRODUCED] INT           NULL,
    [qty_gismt_other]      INT           NULL,
    [status]               NVARCHAR(100) NULL,
    [DocName]              VARCHAR(500)  NULL,
    CONSTRAINT [PK_WorkOrder] PRIMARY KEY CLUSTERED ([Id] ASC),
    CONSTRAINT [UC_WorkOrder_WorkOrder] UNIQUE NONCLUSTERED ([WorkOrder] ASC)
);

CREATE TABLE [dbo].[Kitu](
    [Kitu_id]           INT           NOT NULL IDENTITY(1,1),
    [CodKitu]           VARCHAR(50)   NOT NULL,
    [KituStatusCalisto] SMALLINT      NULL,
    [KituStatusGISMT]   TINYINT       NULL,
    [InnGISMTKitu]      NVARCHAR(20)  NULL,
    [OwnerNameKitu]     NVARCHAR(200) NULL,
    [MonthId]           TINYINT       NOT NULL,
    [last_update]       DATETIME      NULL,
    CONSTRAINT [PK_Kitu] PRIMARY KEY CLUSTERED 
    (
        [MonthId] ASC, [Kitu_id] ASC
    ),
    CONSTRAINT [UC_Kitu_CodKitu] UNIQUE NONCLUSTERED ([MonthId] ASC, [CodKitu] ASC),
    CONSTRAINT [UC_Kitu_Id]     UNIQUE NONCLUSTERED ([MonthId] ASC, [Kitu_id] ASC),
    CONSTRAINT [FK_Kitu_Month] FOREIGN KEY ([MonthId]) REFERENCES [dbo].[DimMonth]([MonthId]),
    CONSTRAINT [FK_Kitu_StatusGISMT] FOREIGN KEY ([KituStatusGISMT]) REFERENCES [dbo].[DimStatusGISMT]([StatusId])
);

CREATE TABLE [dbo].[Kigu](
    [Kigu_id]                INT           NOT NULL IDENTITY(1,1),
    [CodKigu]                VARCHAR(50)   NOT NULL,
    [Kitu_id]                INT           NULL,
    [KiguStatusCalisto]      SMALLINT      NULL,
    [KiguStatusGISMT]        TINYINT       NULL,
    [InnGISMTKigu]           NVARCHAR(20)  NULL,
    [OwnerNameKigu]          NVARCHAR(200) NULL,
    [CountKi_in_KiguCalisto] INT           NULL,
    [CountKi_in_KiguGISMT]   INT           NULL,
    [MonthId]                TINYINT       NOT NULL,
    [last_update]            DATETIME      NULL,
    CONSTRAINT [PK_Kigu] PRIMARY KEY CLUSTERED 
    (
        [MonthId] ASC, [Kigu_id] ASC
    ),
    CONSTRAINT [UC_Kigu_CodKigu] UNIQUE NONCLUSTERED ([MonthId] ASC, [CodKigu] ASC),
    CONSTRAINT [UC_Kigu_Id]     UNIQUE NONCLUSTERED ([MonthId] ASC, [Kigu_id] ASC),
    CONSTRAINT [FK_Kigu_Month] FOREIGN KEY ([MonthId]) REFERENCES [dbo].[DimMonth]([MonthId]),
    CONSTRAINT [FK_Kigu_StatusGISMT] FOREIGN KEY ([KiguStatusGISMT]) REFERENCES [dbo].[DimStatusGISMT]([StatusId]),
    CONSTRAINT [FK_Kigu_Kitu] FOREIGN KEY ([MonthId], [Kitu_id]) REFERENCES [dbo].[Kitu]([MonthId], [Kitu_id])
);

CREATE TABLE [dbo].[Serial](
    [MonthId]         TINYINT       NOT NULL,
    [NtinKi_id]       INT           NOT NULL,
    [CodKIi]          VARCHAR(50)   NOT NULL,
    [Kigu_id]         INT           NULL,
    [KiStatusCalisto] SMALLINT      NULL,
    [KiStatusGISMT]   TINYINT       NULL,
    [InnGISMTKi]      NVARCHAR(20)  NULL,
    [OwnerNameKi]     NVARCHAR(200) NULL,
    [Workorder_Id]    INT           NULL,
    [KiExpiry]        DATE          NULL,
    [KiProd_date]     DATE          NOT NULL,
    [creat_date]      DATETIME      NOT NULL,
    [FullCodKI]       VARCHAR(100)  NULL, -- вычисляемый в БД, в ERD показываем как обычный
    CONSTRAINT [PK_Serial] PRIMARY KEY CLUSTERED 
    (
        [MonthId] ASC, [NtinKi_id] ASC, [CodKIi] ASC
    ),
    CONSTRAINT [FK_Serial_Month]     FOREIGN KEY ([MonthId])      REFERENCES [dbo].[DimMonth]([MonthId]),
    CONSTRAINT [FK_Serial_NtinKi]    FOREIGN KEY ([NtinKi_id])    REFERENCES [dbo].[ntins]([id]),
    CONSTRAINT [FK_Serial_WorkOrder] FOREIGN KEY ([Workorder_Id]) REFERENCES [dbo].[WorkOrder]([Id]),
    CONSTRAINT [FK_Serial_Kigu]      FOREIGN KEY ([MonthId], [Kigu_id]) REFERENCES [dbo].[Kigu]([MonthId], [Kigu_id]),
    CONSTRAINT [FK_Serial_StatusGISMT] FOREIGN KEY ([KiStatusGISMT]) REFERENCES [dbo].[DimStatusGISMT]([StatusId])
);