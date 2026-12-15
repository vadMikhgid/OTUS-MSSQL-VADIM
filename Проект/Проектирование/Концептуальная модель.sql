-- ============================================================
-- MARK — DDL для импорта в ERD Editor (dineug.vuerd-vscode)
-- ============================================================

CREATE TABLE [dbo].[Owners](
    [OwnerId]    SMALLINT      NOT NULL,
    [Inn]        NVARCHAR(20)  NULL,
    [OwnerName]  NVARCHAR(200) NULL,
    CONSTRAINT [PK_Owners] PRIMARY KEY CLUSTERED ([OwnerId] ASC)
);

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

CREATE TABLE [dbo].[DimStatusCalisto](
    [StatusId]    SMALLINT      NOT NULL,
    [StatusName]  VARCHAR(50)   NOT NULL,
    [Description] NVARCHAR(200) NULL,
    CONSTRAINT [PK_DimStatusCalisto] PRIMARY KEY CLUSTERED ([StatusId] ASC)
);

CREATE TABLE [dbo].[ntins](
    [id]    INT          NOT NULL,
    [ntin]  VARCHAR(20)  NOT NULL,
    [level] SMALLINT     NOT NULL,
    CONSTRAINT [PK_ntins] PRIMARY KEY CLUSTERED ([id] ASC),
    CONSTRAINT [UC_ntins_ntin] UNIQUE NONCLUSTERED ([ntin] ASC)
);

CREATE TABLE [dbo].[WorkOrder](
    [Id]                   INT           NOT NULL,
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

CREATE TABLE [dbo].[Kitu](
    [Kitu_id]                    INT           NOT NULL,
    [CodKitu]                    VARCHAR(20)   NOT NULL,
    [KituStatusCalisto]          SMALLINT      NULL,
    [KituStatusGISMT]            TINYINT       NULL,
    [OwnerId]                    SMALLINT      NULL,
    [Workorder_Id]               INT           NULL,
    [CountKigu_in_KituCalisto]   TINYINT       NULL,
    [CountKigu_in_KituGISMT]     TINYINT       NULL,
    [last_update]                DATETIME      NULL,
    CONSTRAINT [PK_Kitu] PRIMARY KEY CLUSTERED ([Kitu_id] ASC),
    CONSTRAINT [UC_Kitu_CodKitu]       UNIQUE NONCLUSTERED ([CodKitu] ASC),
    CONSTRAINT [FK_Kitu_StatusGISMT]   FOREIGN KEY ([KituStatusGISMT])   REFERENCES [dbo].[DimStatusGISMT]([StatusId]),
    CONSTRAINT [FK_Kitu_StatusCalisto] FOREIGN KEY ([KituStatusCalisto]) REFERENCES [dbo].[DimStatusCalisto]([StatusId]),
    CONSTRAINT [FK_Kitu_Owner]         FOREIGN KEY ([OwnerId])           REFERENCES [dbo].[Owners]([OwnerId]),
    CONSTRAINT [FK_Kitu_WorkOrder]     FOREIGN KEY ([Workorder_Id])      REFERENCES [dbo].[WorkOrder]([Id])
);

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
    ),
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

CREATE TABLE [dbo].[Documents](
    [DocId]            INT           NOT NULL,
    [DocName]          NVARCHAR(500) NOT NULL,
    [ProcessResult]    NVARCHAR(20)  NOT NULL,
    [DescriptionError] NVARCHAR(MAX) NULL,
    [Workorder_Id]     INT           NULL,
    [creat_date]       DATETIME      NOT NULL,
    CONSTRAINT [PK_Documents] PRIMARY KEY CLUSTERED ([DocId] ASC),
    CONSTRAINT [FK_Documents_WorkOrder] FOREIGN KEY ([Workorder_Id]) REFERENCES [dbo].[WorkOrder]([Id])
);