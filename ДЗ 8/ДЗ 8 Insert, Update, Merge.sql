USE WideWorldImporters
--Insert, Update, Merge
--Цель: применить команды INSERT, UPDATE, DELETE, MERGE для изменения данных и освоить утилиту bcp для их выгрузки и загрузки.
-- Описание/Пошаговая инструкция выполнения домашнего задания:

-- 1. Довставлять в базу пять записей используя insert в таблицу Customers или Suppliers
USE WideWorldImporters;

-- Вставка 5 новых записей в Sales.Customers
INSERT INTO Sales.Customers (
    CustomerName,
    BillToCustomerID,
    CustomerCategoryID,
    BuyingGroupID,
    PrimaryContactPersonID,
    AlternateContactPersonID,
    DeliveryMethodID,
    DeliveryCityID,
    PostalCityID,
    CreditLimit,
    AccountOpenedDate,
    StandardDiscountPercentage,
    IsStatementSent,
    IsOnCreditHold,
    PaymentDays,
    PhoneNumber,
    FaxNumber,
    DeliveryRun,
    RunPosition,
    WebsiteURL,
    DeliveryAddressLine1,
    DeliveryAddressLine2,
    DeliveryPostalCode,
    PostalAddressLine1,
    PostalAddressLine2,
    PostalPostalCode,
    LastEditedBy)
    OUTPUT inserted.CustomerID
VALUES (N'ООО "Клиент 8"', 1, 3, NULL, 1, NULL, 3, 1, 1, 1000.00, '2024-01-01', 0.000, 0, 0, 30, N'123-456-7890', N'123-456-7891', NULL, NULL, N'http://client1.local', N'Улица 1', NULL, N'123456', N'Улица 1', NULL, N'123456', 1),
    (N'ИП "Клиент 9"', 1, 3, NULL, 1, NULL, 3, 1, 1, NULL, '2024-02-01', 0.000, 0, 0, 30, N'234-567-8901', N'123-456-7892', NULL, NULL, N'http://client2.local', N'Улица 2', NULL, N'234567', N'Улица 2', NULL, N'234567', 1),
    (N'ООО "Клиент 10"', 1, 3, NULL, 1, NULL, 3, 1, 1, 500.00, '2024-03-01', 0.000, 0, 0, 30, N'345-678-9012', N'123-456-7893', NULL, NULL, N'http://client3.local', N'Улица 3', NULL, N'345678', N'Улица 3', NULL, N'345678', 1),
    (N'ЗАО "Клиент 11"', 1, 3, NULL, 1, NULL, 3, 1, 1, NULL, '2024-04-01', 0.000, 0, 0, 30, N'456-789-0123', N'123-456-7894', NULL, NULL, N'http://client4.local', N'Улица 4', NULL, N'456789', N'Улица 4', NULL, N'456789', 1),
    (N'ООО "Клиент 12"', 1, 3, NULL, 1, NULL, 3, 1, 1, 2000.00, '2024-05-01', 0.000, 0, 0, 30, N'567-890-1234', N'123-456-7895', NULL, NULL, N'http://client5.local', N'Улица 5', NULL, N'567890', N'Улица 5', NULL, N'567890', 1);


--проверка
SELECT TOP 10 *
FROM Sales.Customers 
ORDER BY CustomerID DESC;

-- 2. Удалите одну запись из Customers, которая была вами добавлена
declare @tableVar TABLE ( CustomerID int)
INSERT INTO Sales.Customers (
    CustomerName,
    BillToCustomerID,
    CustomerCategoryID,
    BuyingGroupID,
    PrimaryContactPersonID,
    AlternateContactPersonID,
    DeliveryMethodID,
    DeliveryCityID,
    PostalCityID,
    CreditLimit,
    AccountOpenedDate,
    StandardDiscountPercentage,
    IsStatementSent,
    IsOnCreditHold,
    PaymentDays,
    PhoneNumber,
    FaxNumber,
    DeliveryRun,
    RunPosition,
    WebsiteURL,
    DeliveryAddressLine1,
    DeliveryAddressLine2,
    DeliveryPostalCode,
    PostalAddressLine1,
    PostalAddressLine2,
    PostalPostalCode,
    LastEditedBy)
    OUTPUT inserted.CustomerID INTO @tableVar
VALUES (N'ООО "Клиент 20"', 1, 3, NULL, 1, NULL, 3, 1, 1, 1000.00, '2024-01-01', 0.000, 0, 0, 30, N'123-456-7890', N'123-456-7891', NULL, NULL, N'http://client1.local', N'Улица 1', NULL, N'123456', N'Улица 1', NULL, N'123456', 1)


DELETE FROM Sales.Customers
OUTPUT DELETED.CustomerID, DELETED.CustomerName
WHERE CustomerID IN (SELECT TOP 1 CustomerID FROM @tableVar); -- В рамках одного запроса(транзакции) с вставкой
--WHERE CustomerID = 1074
--WHERE CustomerID = SCOPE_IDENTITY() -- В рамках одного запроса(транзакции) с вставкой

-- 3. Изменить одну запись, из добавленных через UPDATE

UPDATE Sales.Customers
SET CreditLimit   = 7500.00,
    PhoneNumber   = N'999-000-1111',
    PaymentDays   = 45
WHERE CustomerID = 1071;

-- 4. Написать MERGE, который вставит запись в клиенты, если ее там нет, и изменит если она уже есть

USE WideWorldImporters;
GO

--Защита: если в target уже есть дубликаты по CustomerName — MERGE не запускаем
IF EXISTS (
    SELECT 1
    FROM Sales.Customers
    WHERE CustomerName = N'ООО "Мерж Клиент"'
    GROUP BY CustomerName
    HAVING COUNT(*) > 1
)
BEGIN
    RAISERROR(N'В Sales.Customers уже есть дубликаты по CustomerName = ''ООО "Мерж Клиент''. MERGE отменён.', 16, 1);
    RETURN;
END;

-- 1. MERGE с гарантированно одной строкой в source
MERGE Sales.Customers AS target
USING (
    SELECT
        N'ООО "Мерж Клиент"'   AS CustomerName,
        1                      AS BillToCustomerID,
        3                      AS CustomerCategoryID,
        NULL                   AS BuyingGroupID,
        1                      AS PrimaryContactPersonID,
        NULL                   AS AlternateContactPersonID,
        3                      AS DeliveryMethodID,
        1                      AS DeliveryCityID,
        1                      AS PostalCityID,
        5000.00                AS CreditLimit,
        '2024-06-01'           AS AccountOpenedDate,
        0.000                  AS StandardDiscountPercentage,
        0                      AS IsStatementSent,
        0                      AS IsOnCreditHold,
        30                     AS PaymentDays,
        N'777-888-9999'        AS PhoneNumber,
        N'999-888-9999'        AS FaxNumber,
        NULL                   AS DeliveryRun,
        NULL                   AS RunPosition,
        N'http://merge-client.local' AS WebsiteURL,
        N'Улица Мерж'          AS DeliveryAddressLine1,
        NULL                   AS DeliveryAddressLine2,
        N'777777'              AS DeliveryPostalCode,
        N'Улица Мерж'          AS PostalAddressLine1,
        NULL                   AS PostalAddressLine2,
        N'777777'              AS PostalPostalCode,
        1                      AS LastEditedBy
) AS source
ON target.CustomerName = source.CustomerName
WHEN MATCHED THEN
    UPDATE SET
        CreditLimit     = source.CreditLimit,
        PhoneNumber     = source.PhoneNumber,
        PaymentDays     = source.PaymentDays,
        LastEditedBy    = source.LastEditedBy
WHEN NOT MATCHED BY TARGET THEN
    INSERT (
        CustomerName, BillToCustomerID, CustomerCategoryID, BuyingGroupID,
        PrimaryContactPersonID, AlternateContactPersonID, DeliveryMethodID,
        DeliveryCityID, PostalCityID, CreditLimit, AccountOpenedDate,
        StandardDiscountPercentage, IsStatementSent, IsOnCreditHold, PaymentDays,
        PhoneNumber, FaxNumber, DeliveryRun, RunPosition, WebsiteURL,
        DeliveryAddressLine1, DeliveryAddressLine2, DeliveryPostalCode,
        PostalAddressLine1, PostalAddressLine2, PostalPostalCode, LastEditedBy
    )
    VALUES (
        source.CustomerName, source.BillToCustomerID, source.CustomerCategoryID, source.BuyingGroupID,
        source.PrimaryContactPersonID, source.AlternateContactPersonID, source.DeliveryMethodID,
        source.DeliveryCityID, source.PostalCityID, source.CreditLimit, source.AccountOpenedDate,
        source.StandardDiscountPercentage, source.IsStatementSent, source.IsOnCreditHold, source.PaymentDays,
        source.PhoneNumber, source.FaxNumber, source.DeliveryRun, source.RunPosition, source.WebsiteURL,
        source.DeliveryAddressLine1, source.DeliveryAddressLine2, source.DeliveryPostalCode,
        source.PostalAddressLine1, source.PostalAddressLine2, source.PostalPostalCode, source.LastEditedBy
    )
OUTPUT $action AS MergeAction,
       inserted.CustomerID,
       inserted.CustomerName,
       deleted.CustomerID AS OldCustomerID;
GO
-- 5. Напишите запрос, который выгрузит данные через bcp out и загрузить через bulk insert

-- Чтобы разрешить изменение дополнительных параметров.  
EXEC sp_configure 'show advanced options', 1;  
GO  
-- Чтобы обновить текущее настроенное значение для дополнительных параметров
RECONFIGURE;  
GO  
-- включить эту функцию  
EXEC sp_configure 'xp_cmdshell', 1;  
GO  
-- Чтобы обновить текущее настроенное значение для этой функции 
RECONFIGURE;  
GO  

SELECT @@SERVERNAME
exec master..xp_cmdshell 'bcp "[WideWorldImporters].Sales.InvoiceLines" out  "E:\sql\InvoiceLines2.txt" -T -w -t"@eu&$1&" -S DESKTOP-I335RTD\MS_SQL_2025'
--E:\sql на папку пришлось выдать права.
drop table if exists Sales.InvoiceLines_temp
-- копируем структуру таблицы
select * into Sales.InvoiceLines_temp from Sales.InvoiceLines where 1=0

BULK INSERT Sales.InvoiceLines_temp
FROM "E:\sql\InvoiceLines2.txt"
WITH (
		BATCHSIZE = 1000,       -- commit every 1000 rows
		DATAFILETYPE = 'widechar', -- file uses Unicode widechar format (BCP -w)
		FIELDTERMINATOR = '@eu&$1&', -- custom delimiter used in the BCP command above
		ROWTERMINATOR ='\n',   -- newline row terminator (may need '\r\n' for Windows files)
		KEEPNULLS,
		TABLOCK         
		);

-- выключить эту функцию  
EXEC sp_configure 'xp_cmdshell', 0;  
GO  
-- Чтобы обновить текущее настроенное значение для этой функции 
RECONFIGURE;  
GO  
-- скрываем дополнительные параметры
EXEC sp_configure 'show advanced options', 0;  
GO  
-- Чтобы обновить текущее настроенное значение для дополнительных параметров
RECONFIGURE;  
GO  
--что получилось
select Count(*) from Sales.InvoiceLines_temp
select * from Sales.InvoiceLines_temp
drop table if exists Sales.InvoiceLines_temp