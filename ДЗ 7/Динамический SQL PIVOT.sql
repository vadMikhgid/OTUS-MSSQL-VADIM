USE WideWorldImporters;
GO

DECLARE @cols NVARCHAR(MAX) = N'';
DECLARE @sql  NVARCHAR(MAX);
DECLARE @i    INT = 1;
DECLARE @cnt  INT;
DECLARE @name NVARCHAR(128);

-- 1. Считаем количество уникальных имен (663)
SELECT @cnt = COUNT(*) FROM (
    SELECT DISTINCT c.CustomerName
    FROM Sales.Invoices i
    JOIN Sales.Customers c ON i.CustomerID = c.CustomerID
    WHERE i.InvoiceDate IS NOT NULL
) AS u;

-- 2. Собираем имена в цикле
WHILE @i <= @cnt
BEGIN
    SELECT @name = CustomerName
    FROM (
        SELECT CustomerName,
               ROW_NUMBER() OVER (ORDER BY CustomerName) AS rn
        FROM (
            SELECT DISTINCT c.CustomerName
            FROM Sales.Invoices i
            JOIN Sales.Customers c ON i.CustomerID = c.CustomerID
            WHERE i.InvoiceDate IS NOT NULL
        ) AS u
    ) AS t
    WHERE rn = @i;

    SET @cols = @cols + CASE WHEN @i = 1 THEN N'' ELSE N',' END + QUOTENAME(@name);
    SET @i = @i + 1;
END

-- 3. Формируем динамический PIVOT
SET @sql = N'
SELECT 
    CONVERT(varchar(10), p.InvoiceMonth, 104) AS InvoiceMonth,
    ' + @cols + N'
FROM (
    SELECT 
        DATEFROMPARTS(YEAR(i.InvoiceDate), MONTH(i.InvoiceDate), 1) AS InvoiceMonth,
        c.CustomerName AS CustomerName,
        i.InvoiceID
    FROM Sales.Invoices i
    JOIN Sales.Customers c ON i.CustomerID = c.CustomerID
    WHERE i.InvoiceDate IS NOT NULL
) AS src
PIVOT (
    COUNT(InvoiceID)
    FOR CustomerName IN (' + @cols + N')
) AS p
ORDER BY p.InvoiceMonth;';

-- 4. Выполняем
EXEC sp_executesql @sql;