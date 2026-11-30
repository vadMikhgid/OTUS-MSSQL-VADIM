/*
Домашнее задание по курсу MS SQL Server Developer в OTUS.

Занятие "05 - Операторы CROSS APPLY, PIVOT, UNPIVOT".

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
1. Требуется написать запрос, который в результате своего выполнения 
формирует сводку по количеству покупок в разрезе клиентов и месяцев.
В строках должны быть месяцы (дата начала месяца), в столбцах - клиенты.

Клиентов взять с ID 2-6, это все подразделение Tailspin Toys.
Имя клиента нужно поменять так чтобы осталось только уточнение.
Например, исходное значение "Tailspin Toys (Gasport, NY)" - вы выводите только "Gasport, NY".
Дата должна иметь формат dd.mm.yyyy, например, 25.12.2019.

Пример, как должны выглядеть результаты:
-------------+--------------------+--------------------+-------------+--------------+------------
InvoiceMonth | Peeples Valley, AZ | Medicine Lodge, KS | Gasport, NY | Sylvanite, MT | Jessie, ND
-------------+--------------------+--------------------+-------------+--------------+------------
01.01.2013   |      3             |        1           |      4      |      2        |     2
01.02.2013   |      7             |        3           |      4      |      2        |     1
-------------+--------------------+--------------------+-------------+--------------+------------
*/

SELECT 
    CONVERT(varchar(10), p.InvoiceMonth, 104) AS InvoiceMonth,
    ISNULL([Peeples Valley, AZ], 0)  AS [Peeples Valley, AZ],
    ISNULL([Medicine Lodge, KS], 0)  AS [Medicine Lodge, KS],
    ISNULL([Gasport, NY], 0)         AS [Gasport, NY],
    ISNULL([Sylvanite, MT], 0)       AS [Sylvanite, MT],
    ISNULL([Jessie, ND], 0)          AS [Jessie, ND]
FROM (
    SELECT 
        DATEFROMPARTS(YEAR(i.InvoiceDate), MONTH(i.InvoiceDate), 1) AS InvoiceMonth,
        LTRIM(RTRIM(
            CASE 
                WHEN CHARINDEX('(', c.CustomerName) > 0 
                 AND CHARINDEX(')', c.CustomerName) > CHARINDEX('(', c.CustomerName)
                THEN SUBSTRING(
                        c.CustomerName,
                        CHARINDEX('(', c.CustomerName) + 1,
                        CHARINDEX(')', c.CustomerName) - CHARINDEX('(', c.CustomerName) - 1
                     )
                ELSE c.CustomerName
            END
        )) AS CustomerShortName,
        i.InvoiceID
    FROM Sales.Invoices i
    JOIN Sales.Customers c ON i.CustomerID = c.CustomerID
    WHERE i.CustomerID BETWEEN 2 AND 6
      AND i.InvoiceDate IS NOT NULL
) AS src
PIVOT (
    COUNT(InvoiceID)
    FOR CustomerShortName IN (
        [Peeples Valley, AZ],
        [Medicine Lodge, KS],
        [Gasport, NY],
        [Sylvanite, MT],
        [Jessie, ND]
    )
) AS p
ORDER BY p.InvoiceMonth;   -- сортировка по исходной дате, а не по строковому алиасу


/*
2. Для всех клиентов с именем, в котором есть "Tailspin Toys"
вывести все адреса, которые есть в таблице, в одной колонке.

Пример результата:
----------------------------+--------------------
CustomerName                | AddressLine
----------------------------+--------------------
Tailspin Toys (Head Office) | Shop 38
Tailspin Toys (Head Office) | 1877 Mittal Road
Tailspin Toys (Head Office) | PO Box 8975
Tailspin Toys (Head Office) | Ribeiroville
----------------------------+--------------------
*/

SELECT CustomerName, AddressLine
FROM (SELECT 
        c.CustomerName,
        v.AddressLine
    FROM Sales.Customers c
    CROSS APPLY (VALUES 
                (c.DeliveryAddressLine1),
                (c.DeliveryAddressLine2),
                (c.PostalAddressLine1),
                (c.PostalAddressLine2)) v(AddressLine)
    WHERE c.CustomerName LIKE '%Tailspin Toys%' AND v.AddressLine <> ''    
    UNION   
    SELECT c.CustomerName, city.CityName
    FROM Sales.Customers c
    JOIN Application.Cities city ON city.CityID IN (c.DeliveryCityID, c.PostalCityID)
    WHERE c.CustomerName LIKE '%Tailspin Toys%') t
ORDER BY CustomerName, AddressLine;
/*
3. В таблице стран (Application.Countries) есть поля с цифровым кодом страны и с буквенным.
Сделайте выборку ИД страны, названия и ее кода так, 
чтобы в поле с кодом был либо цифровой либо буквенный код.

Пример результата:
--------------------------------
CountryId | CountryName | Code
----------+-------------+-------
1         | Afghanistan | AFG
1         | Afghanistan | 4
3         | Albania     | ALB
3         | Albania     | 8
----------+-------------+-------
*/

SELECT 
    c.CountryID,
    c.CountryName,
    v.Code
FROM Application.Countries c
CROSS APPLY (VALUES 
            (c.IsoAlpha3Code),
            (CAST(c.IsoNumericCode AS varchar(10)))) v(Code)
WHERE v.Code IS NOT NULL AND v.Code <> ''
ORDER BY c.CountryID, v.Code;

/*
4. Выберите по каждому клиенту два самых дорогих товара, которые он покупал.
В результатах должно быть ид клиета, его название, ид товара, цена, дата покупки.
*/

SELECT 
    c.CustomerID,
    c.CustomerName,
    top2.StockItemID,
    top2.UnitPrice,
    top2.LastPurchaseDate AS InvoiceDate
FROM Sales.Customers c
CROSS APPLY (
    SELECT TOP 2
        r.StockItemID,
        r.UnitPrice,
        r.InvoiceDate AS LastPurchaseDate
    FROM (
        SELECT 
            il.StockItemID,
            il.UnitPrice,
            i.InvoiceDate,
            ROW_NUMBER() OVER (
                PARTITION BY il.StockItemID
                ORDER BY il.UnitPrice DESC, i.InvoiceDate DESC
            ) AS rn
        FROM Sales.Invoices i
        JOIN Sales.InvoiceLines il ON i.InvoiceID = il.InvoiceID
        WHERE i.CustomerID = c.CustomerID
    ) r
    WHERE r.rn = 1
    ORDER BY r.UnitPrice DESC, r.InvoiceDate DESC
) top2
ORDER BY c.CustomerID, top2.UnitPrice DESC;
