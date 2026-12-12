/*
Домашнее задание по курсу MS SQL Server Developer в OTUS.

Занятие "08 - Выборки из XML и JSON полей".

Задания выполняются с использованием базы данных WideWorldImporters.

Бэкап БД можно скачать отсюда:
https://github.com/Microsoft/sql-server-samples/releases/tag/wide-world-importers-v1.0
Нужен WideWorldImporters-Full.bak

Описание WideWorldImporters от Microsoft:
* https://docs.microsoft.com/ru-ru/sql/samples/wide-world-importers-what-is
* https://docs.microsoft.com/ru-ru/sql/samples/wide-world-importers-oltp-database-catalog
*/

-- ---------------------------------------------------------------------------
-- Задание - написать выборки для получения указанных ниже данных.
-- ---------------------------------------------------------------------------

USE WideWorldImporters

/*
Примечания к заданиям 1, 2:
* Если с выгрузкой в файл будут проблемы, то можно сделать просто SELECT c результатом в виде XML. 
* Если у вас в проекте предусмотрен экспорт/импорт в XML, то можете взять свой XML и свои таблицы.
* Если с этим XML вам будет скучно, то можете взять любые открытые данные и импортировать их в таблицы (например, с https://data.gov.ru).
* Пример экспорта/импорта в файл https://docs.microsoft.com/en-us/sql/relational-databases/import-export/examples-of-bulk-import-and-export-of-xml-documents-sql-server
*/


/*
1. В личном кабинете есть файл StockItems.xml.
Это данные из таблицы Warehouse.StockItems.
Преобразовать эти данные в плоскую таблицу с полями, аналогичными Warehouse.StockItems.
Поля: StockItemName, SupplierID, UnitPackageID, OuterPackageID, QuantityPerOuter, TypicalWeightPerUnit, LeadTimeDays, IsChillerStock, TaxRate, UnitPrice 

Загрузить эти данные в таблицу Warehouse.StockItems: 
существующие записи в таблице обновить, отсутствующие добавить (сопоставлять записи по полю StockItemName). 

Сделать два варианта: с помощью OPENXML и через XQuery.
*/
-- с помощью OPENXML
    DECLARE @xml XML

    SELECT @xml = BulkColumn
    FROM OPENROWSET(BULK 'E:\sql\StockItems.xml', SINGLE_BLOB) as t

    DECLARE @hDoc INT;
    EXEC sp_xml_preparedocument @hDoc OUTPUT, @xml;

    --просмотр
    SELECT *
    FROM OPENXML(@hDoc, '/StockItems/Item')
    WITH (
        StockItemName        NVARCHAR(100)  ' @Name ',
        SupplierID           INT            'SupplierID',
        UnitPackageID        INT            'Package/UnitPackageID',
        OuterPackageID       INT            'Package/OuterPackageID',
        QuantityPerOuter     INT            'Package/QuantityPerOuter',
        TypicalWeightPerUnit DECIMAL(18,3)  'Package/TypicalWeightPerUnit',
        LeadTimeDays         INT            'LeadTimeDays',
        IsChillerStock       BIT            'IsChillerStock',
        TaxRate              DECIMAL(18,3)  'TaxRate',
        UnitPrice            DECIMAL(18,2)  'UnitPrice'
    );

    -- MERGE с использованием OPENXML
    MERGE Warehouse.StockItems AS target
    USING (
        SELECT *
        FROM OPENXML(@hDoc, '/StockItems/Item')
        WITH (
            StockItemName        NVARCHAR(100)  ' @Name ',
            SupplierID           INT            'SupplierID',
            UnitPackageID        INT            'Package/UnitPackageID',
            OuterPackageID       INT            'Package/OuterPackageID',
            QuantityPerOuter     INT            'Package/QuantityPerOuter',
            TypicalWeightPerUnit DECIMAL(18,3)  'Package/TypicalWeightPerUnit',
            LeadTimeDays         INT            'LeadTimeDays',
            IsChillerStock       BIT            'IsChillerStock',
            TaxRate              DECIMAL(18,3)  'TaxRate',
            UnitPrice            DECIMAL(18,2)  'UnitPrice'
        )
    ) AS source
    ON target.StockItemName = source.StockItemName
    WHEN MATCHED THEN
        UPDATE SET
            SupplierID           = source.SupplierID,
            UnitPackageID        = source.UnitPackageID,
            OuterPackageID       = source.OuterPackageID,
            QuantityPerOuter     = source.QuantityPerOuter,
            TypicalWeightPerUnit = source.TypicalWeightPerUnit,
            LeadTimeDays         = source.LeadTimeDays,
            IsChillerStock       = source.IsChillerStock,
            TaxRate              = source.TaxRate,
            UnitPrice            = source.UnitPrice
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (
            StockItemName, SupplierID, UnitPackageID, OuterPackageID,
            QuantityPerOuter, TypicalWeightPerUnit, LeadTimeDays,
            IsChillerStock, TaxRate, UnitPrice,
            LastEditedBy
            -- ValidFrom и ValidTo не указывать, система сгенерирует автоматически
        )
        VALUES (
            source.StockItemName, source.SupplierID, source.UnitPackageID, source.OuterPackageID,
            source.QuantityPerOuter, source.TypicalWeightPerUnit, source.LeadTimeDays,
            source.IsChillerStock, source.TaxRate, source.UnitPrice,
            1
        )
    OUTPUT $action AS MergeAction, inserted.StockItemID, inserted.StockItemName;
    EXEC sp_xml_removedocument @hDoc;


-- 2. XQuery


DECLARE @xml XML
SELECT @xml = BulkColumn
FROM OPENROWSET(BULK 'E:\sql\StockItems.xml', SINGLE_BLOB) as t

-- 2. MERGE с использованием XQuery     
MERGE Warehouse.StockItems AS target
USING (
    SELECT
        Item.value('@Name[1]',                          'NVARCHAR(100)') AS StockItemName,
        Item.value('(SupplierID/text())[1]',            'INT')           AS SupplierID,
        Item.value('(Package/UnitPackageID/text())[1]', 'INT')           AS UnitPackageID,
        Item.value('(Package/OuterPackageID/text())[1]','INT')           AS OuterPackageID,
        Item.value('(Package/QuantityPerOuter/text())[1]', 'INT')        AS QuantityPerOuter,
        Item.value('(Package/TypicalWeightPerUnit/text())[1]', 'DECIMAL(18,3)') AS TypicalWeightPerUnit,
        Item.value('(LeadTimeDays/text())[1]',          'INT')           AS LeadTimeDays,
        Item.value('(IsChillerStock/text())[1]',        'BIT')           AS IsChillerStock,
        Item.value('(TaxRate/text())[1]',               'DECIMAL(18,3)') AS TaxRate,
        Item.value('(UnitPrice/text())[1]',             'DECIMAL(18,2)') AS UnitPrice
    FROM @xml.nodes('/StockItems/Item') AS T(Item)
) AS source
ON target.StockItemName = source.StockItemName
WHEN MATCHED THEN
    UPDATE SET
        SupplierID           = source.SupplierID,
        UnitPackageID        = source.UnitPackageID,
        OuterPackageID       = source.OuterPackageID,
        QuantityPerOuter     = source.QuantityPerOuter,
        TypicalWeightPerUnit = source.TypicalWeightPerUnit,
        LeadTimeDays         = source.LeadTimeDays,
        IsChillerStock       = source.IsChillerStock,
        TaxRate              = source.TaxRate,
        UnitPrice            = source.UnitPrice
WHEN NOT MATCHED BY TARGET THEN
    INSERT (
        StockItemName, SupplierID, UnitPackageID, OuterPackageID,
        QuantityPerOuter, TypicalWeightPerUnit, LeadTimeDays,
        IsChillerStock, TaxRate, UnitPrice,
        LastEditedBy
    )
    VALUES (
        source.StockItemName, source.SupplierID, source.UnitPackageID, source.OuterPackageID,
        source.QuantityPerOuter, source.TypicalWeightPerUnit, source.LeadTimeDays,
        source.IsChillerStock, source.TaxRate, source.UnitPrice,
        1
    )
    OUTPUT $action AS MergeAction, inserted.StockItemID, inserted.StockItemName;


/*
2. Выгрузить данные из таблицы StockItems в такой же xml-файл, как StockItems.xml
*/


SELECT
    StockItemName       AS [Item/@Name],
    SupplierID          AS [Item/SupplierID],
    UnitPackageID       AS [Item/Package/UnitPackageID],
    OuterPackageID      AS [Item/Package/OuterPackageID],
    QuantityPerOuter    AS [Item/Package/QuantityPerOuter],
    CAST(TypicalWeightPerUnit AS DECIMAL(18,3)) AS [Item/Package/TypicalWeightPerUnit],
    LeadTimeDays        AS [Item/LeadTimeDays],
    CAST(IsChillerStock AS INT)                 AS [Item/IsChillerStock],
    CAST(TaxRate AS DECIMAL(18,3))              AS [Item/TaxRate],
    CAST(UnitPrice AS DECIMAL(18,2))            AS [Item/UnitPrice]
FROM Warehouse.StockItems
FOR XML PATH(''), ROOT('StockItems_OUT'), TYPE;


/*
3. В таблице Warehouse.StockItems в колонке CustomFields есть данные в JSON.
Написать SELECT для вывода:
- StockItemID
- StockItemName
- CountryOfManufacture (из CustomFields)
- FirstTag (из поля CustomFields, первое значение из массива Tags)
*/

SELECT
    s.StockItemID,
    s.StockItemName,
    JSON_VALUE(s.CustomFields, '$.CountryOfManufacture') AS CountryOfManufacture,
    (
        SELECT TOP (1) [value]
        FROM OPENJSON(s.CustomFields, '$.Tags')
        ORDER BY [key]
    ) AS FirstTag
FROM Warehouse.StockItems AS s;

/*
4. Найти в StockItems строки, где есть тэг "Vintage".
Вывести: 
- StockItemID
- StockItemName
- (опционально) все теги (из CustomFields) через запятую в одном поле

Тэги искать в поле CustomFields, а не в Tags.
Запрос написать через функции работы с JSON.
Для поиска использовать равенство, использовать LIKE запрещено.

Должно быть в таком виде:
... where ... = 'Vintage'

Так принято не будет:
... where ... Tags like '%Vintage%'
... where ... CustomFields like '%Vintage%' 
*/


SELECT
    s.StockItemID,
    s.StockItemName,
    STRING_AGG(t.[value], N', ') AS AllTags
FROM Warehouse.StockItems AS s
CROSS APPLY OPENJSON(s.CustomFields, '$.Tags')
    WITH ([value] NVARCHAR(200) '$') AS t
GROUP BY s.StockItemID, s.StockItemName
HAVING MAX(CASE WHEN t.[value] = N'Vintage' THEN 1 ELSE 0 END) = 1;