/*
Домашнее задание по курсу MS SQL Server Developer в OTUS.

Занятие "06 - Оконные функции".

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
1. Сделать расчет суммы продаж нарастающим итогом по месяцам с 2015 года 
(в рамках одного месяца он будет одинаковый, нарастать будет в течение времени выборки).
Выведите: id продажи, название клиента, дату продажи, сумму продажи, сумму нарастающим итогом
Продажи можно взять из таблицы Invoices.
Нарастающий итог должен быть без оконной функции.
Пример:
-------------+----------------------------
Дата продажи | Нарастающий итог по месяцу
-------------+----------------------------
 2015-01-29   | 4801725.31
 2015-01-30	 | 4801725.31
 2015-01-31	 | 4801725.31
 2015-02-01	 | 9626342.98
 2015-02-02	 | 9626342.98
 2015-02-03	 | 9626342.98
Продажи можно взять из таблицы Invoices.
Нарастающий итог должен быть без оконной функции.
*/

with MonthlyTotals as (
    select 
        year(i2.InvoiceDate) as InvYear, 
        month(i2.InvoiceDate) as InvMonth, 
        sum(il2.ExtendedPrice) as MonthTotal
    from Sales.Invoices as i2
    join Sales.InvoiceLines as il2 on i2.InvoiceID = il2.InvoiceID
    where i2.InvoiceDate >= '2015-01-01'
    group by year(i2.InvoiceDate), month(i2.InvoiceDate)
),
-- Шаг 2: Считаем нарастающий итог для каждого месяца (выполняется 1 раз)
RunningTotals as (
    select 
        m1.InvYear, 
        m1.InvMonth, 
        sum(m2.MonthTotal) as RunningTotal
    from MonthlyTotals as m1
    join MonthlyTotals as m2 
      on m2.InvYear < m1.InvYear 
      or (m2.InvYear = m1.InvYear and m2.InvMonth <= m1.InvMonth)
    group by m1.InvYear, m1.InvMonth
)
-- Шаг 3: Выводим результат, просто присоединяя итоги
select 
    i.InvoiceID as [id продажи],
    c.CustomerName as [название клиента],
    i.InvoiceDate as [дата продажи],
    sum(il.ExtendedPrice) as [сумма продажи],
    r.RunningTotal as [Нарастающий итог по месяцу]
from Sales.Invoices as i
join Sales.Customers as c on i.CustomerID = c.CustomerID
join Sales.InvoiceLines as il on i.InvoiceID = il.InvoiceID
join RunningTotals as r on year(i.InvoiceDate) = r.InvYear and month(i.InvoiceDate) = r.InvMonth
where 
    i.InvoiceDate >= '2015-01-01'
group by 
    i.InvoiceID,
    c.CustomerName,
    i.InvoiceDate,
    r.RunningTotal
order by 
    i.InvoiceDate,
    i.InvoiceID;

/*
2. Сделайте расчет суммы нарастающим итогом в предыдущем запросе с помощью оконной функции.
   Сравните производительность запросов 1 и 2 с помощью set statistics time, io on
*/

select 
    it.InvoiceID as [id продажи],
    it.CustomerName as [название клиента],
    it.InvoiceDate as [дата продажи],
    it.InvoiceSum as [сумма продажи],
    rt.RunningTotal as [Нарастающий итог по месяцу]
from (  -- Сумма каждого счёта
        select i.InvoiceID, c.CustomerName, i.InvoiceDate, sum(il.ExtendedPrice) as InvoiceSum
        from Sales.Invoices as i
        join Sales.Customers as c on i.CustomerID = c.CustomerID
        join Sales.InvoiceLines as il on i.InvoiceID = il.InvoiceID
        where i.InvoiceDate >= '2015-01-01'
        group by i.InvoiceID, c.CustomerName, i.InvoiceDate
    ) as it
join ( -- Нарастающий итог по месяцам
        select y, m, 
            sum(MonthTotal) over (order by y, m rows between unbounded preceding and current row) as RunningTotal
        from (-- Общая сумма по каждому месяцу
            select year(InvoiceDate) as y, month(InvoiceDate) as m, sum(il2.ExtendedPrice) as MonthTotal
            from Sales.Invoices as i2
            join Sales.InvoiceLines as il2 on i2.InvoiceID = il2.InvoiceID
            where i2.InvoiceDate >= '2015-01-01'
            group by year(InvoiceDate), month(InvoiceDate)
        ) as mt ) as rt on year(it.InvoiceDate) = rt.y and month(it.InvoiceDate) = rt.m
order by 
    it.InvoiceDate,
    it.InvoiceID;
/*
Время синтаксического анализа и компиляции SQL Server: 
время ЦП = 218 мс, истекшее время = 236 мс.
(затронуто записей: 31440)
Таблица "Worktable". Сканирований: 1, логических операций чтения: 67, физических операций чтения: 0, операций чтения страничного сервера: 0, операций чтения, выполненных с упреждением: 402, операций чтения страничного сервера, выполненных с упреждением: 0, логических операций чтения LOB: 0, физических операций чтения LOB: 0, операций чтения LOB страничного сервера: 0, операций чтения LOB, выполненных с упреждением: 0, операций чтения LOB страничного сервера, выполненных с упреждением: 0.
Таблица "Worktable". Сканирований: 0, логических операций чтения: 0, физических операций чтения: 0, операций чтения страничного сервера: 0, операций чтения, выполненных с упреждением: 0, операций чтения страничного сервера, выполненных с упреждением: 0, логических операций чтения LOB: 0, физических операций чтения LOB: 0, операций чтения LOB страничного сервера: 0, операций чтения LOB, выполненных с упреждением: 0, операций чтения LOB страничного сервера, выполненных с упреждением: 0.
Таблица "InvoiceLines". Сканирований: 3, логических операций чтения: 10403, физических операций чтения: 0, операций чтения страничного сервера: 0, операций чтения, выполненных с упреждением: 0, операций чтения страничного сервера, выполненных с упреждением: 0, логических операций чтения LOB: 0, физических операций чтения LOB: 0, операций чтения LOB страничного сервера: 0, операций чтения LOB, выполненных с упреждением: 0, операций чтения LOB страничного сервера, выполненных с упреждением: 0.
Таблица "Invoices". Сканирований: 3, логических операций чтения: 34200, физических операций чтения: 0, операций чтения страничного сервера: 0, операций чтения, выполненных с упреждением: 0, операций чтения страничного сервера, выполненных с упреждением: 0, логических операций чтения LOB: 0, физических операций чтения LOB: 0, операций чтения LOB страничного сервера: 0, операций чтения LOB, выполненных с упреждением: 0, операций чтения LOB страничного сервера, выполненных с упреждением: 0.
Таблица "Workfile". Сканирований: 0, логических операций чтения: 0, физических операций чтения: 0, операций чтения страничного сервера: 0, операций чтения, выполненных с упреждением: 0, операций чтения страничного сервера, выполненных с упреждением: 0, логических операций чтения LOB: 0, физических операций чтения LOB: 0, операций чтения LOB страничного сервера: 0, операций чтения LOB, выполненных с упреждением: 0, операций чтения LOB страничного сервера, выполненных с упреждением: 0.
Таблица "Customers". Сканирований: 1, логических операций чтения: 40, физических операций чтения: 0, операций чтения страничного сервера: 0, операций чтения, выполненных с упреждением: 0, операций чтения страничного сервера, выполненных с упреждением: 0, логических операций чтения LOB: 0, физических операций чтения LOB: 0, операций чтения LOB страничного сервера: 0, операций чтения LOB, выполненных с упреждением: 0, операций чтения LOB страничного сервера, выполненных с упреждением: 0.

Время работы SQL Server:
Время ЦП = 203 мс, затраченное время = 394 мс.

(затронуто записей: 31440)
Таблица "Worktable". Сканирований: 0, логических операций чтения: 0, физических операций чтения: 0, операций чтения страничного сервера: 0, операций чтения, выполненных с упреждением: 0, операций чтения страничного сервера, выполненных с упреждением: 0, логических операций чтения LOB: 0, физических операций чтения LOB: 0, операций чтения LOB страничного сервера: 0, операций чтения LOB, выполненных с упреждением: 0, операций чтения LOB страничного сервера, выполненных с упреждением: 0.
Таблица "Invoices". Сканирований: 2, логических операций чтения: 22800, физических операций чтения: 0, операций чтения страничного сервера: 0, операций чтения, выполненных с упреждением: 0, операций чтения страничного сервера, выполненных с упреждением: 0, логических операций чтения LOB: 0, физических операций чтения LOB: 0, операций чтения LOB страничного сервера: 0, операций чтения LOB, выполненных с упреждением: 0, операций чтения LOB страничного сервера, выполненных с упреждением: 0.
Таблица "Worktable". Сканирований: 0, логических операций чтения: 0, физических операций чтения: 0, операций чтения страничного сервера: 0, операций чтения, выполненных с упреждением: 0, операций чтения страничного сервера, выполненных с упреждением: 0, логических операций чтения LOB: 0, физических операций чтения LOB: 0, операций чтения LOB страничного сервера: 0, операций чтения LOB, выполненных с упреждением: 0, операций чтения LOB страничного сервера, выполненных с упреждением: 0.
Таблица "Customers". Сканирований: 1, логических операций чтения: 40, физических операций чтения: 0, операций чтения страничного сервера: 0, операций чтения, выполненных с упреждением: 0, операций чтения страничного сервера, выполненных с упреждением: 0, логических операций чтения LOB: 0, физических операций чтения LOB: 0, операций чтения LOB страничного сервера: 0, операций чтения LOB, выполненных с упреждением: 0, операций чтения LOB страничного сервера, выполненных с упреждением: 0.
Таблица "InvoiceLines". Сканирований: 2, логических операций чтения: 10006, физических операций чтения: 0, операций чтения страничного сервера: 0, операций чтения, выполненных с упреждением: 0, операций чтения страничного сервера, выполненных с упреждением: 0, логических операций чтения LOB: 0, физических операций чтения LOB: 0, операций чтения LOB страничного сервера: 0, операций чтения LOB, выполненных с упреждением: 0, операций чтения LOB страничного сервера, выполненных с упреждением: 0.

Время работы SQL Server:
Время ЦП = 141 мс, затраченное время = 336 мс.

Время выполнения: 2026-11-28T14:40:20.7222826+03:00
вывод
в таком исполнении запрос с оконной функцией выполняется быстрее
*/

/*
3. Вывести список 2х самых популярных продуктов (по количеству проданных) 
в каждом месяце за 2016 год (по 2 самых популярных продукта в каждом месяце).
*/

WITH MonthlyProductSales AS (
    -- Шаг 1: группируем продажи по месяцу и продукту
    SELECT 
        MONTH(i.InvoiceDate) AS SaleMonthNum,
        il.StockItemID,
        SUM(il.Quantity) AS TotalQuantity
    FROM Sales.InvoiceLines il
    JOIN Sales.Invoices i ON il.InvoiceID = i.InvoiceID
    WHERE YEAR(i.InvoiceDate) = 2016
    GROUP BY MONTH(i.InvoiceDate), il.StockItemID
),
RankedProducts AS (   
    SELECT 
        SaleMonthNum,
        StockItemID,
        TotalQuantity,
        ROW_NUMBER() OVER (PARTITION BY SaleMonthNum ORDER BY TotalQuantity DESC) AS SalesRank
    FROM MonthlyProductSales
)
SELECT 
    DATENAME(MONTH, DATEFROMPARTS(2016, rp.SaleMonthNum, 1)) + N' 2016' AS SaleMonthName,
    si.StockItemName,
    rp.TotalQuantity,
    rp.SalesRank
FROM RankedProducts rp
JOIN Warehouse.StockItems si ON rp.StockItemID = si.StockItemID
WHERE rp.SalesRank <= 2
ORDER BY rp.SaleMonthNum, rp.SalesRank;

/*
4. Функции одним запросом
Посчитайте по таблице товаров (в вывод также должен попасть ид товара, название, брэнд и цена):
* пронумеруйте записи по названию товара, так чтобы при изменении буквы алфавита нумерация начиналась заново
* посчитайте общее количество товаров и выведете полем в этом же запросе
* посчитайте общее количество товаров в зависимости от первой буквы названия товара
* отобразите следующий id товара исходя из того, что порядок отображения товаров по имени 
* предыдущий ид товара с тем же порядком отображения (по имени)
* названия товара 2 строки назад, в случае если предыдущей строки нет нужно вывести "No items"
* сформируйте 30 групп товаров по полю вес товара на 1 шт

Для этой задачи НЕ нужно писать аналог без аналитических функций.
*/

SELECT 
    StockItemID,
    StockItemName,
    Brand,
    UnitPrice,
    -- Нумерация по названию, сбрасывается при смене первой буквы
    ROW_NUMBER() OVER (PARTITION BY LEFT(StockItemName, 1) ORDER BY StockItemName) AS RowNumByFirstLetter,    
    --  Общее количество товаров (выводится в каждой строке)
    COUNT(*) OVER () AS TotalItemCount,    
    -- Количество товаров с той же первой буквой
    COUNT(*) OVER (PARTITION BY LEFT(StockItemName, 1)) AS CountByFirstLetter,    
    -- Следующий ID товара
    LEAD(StockItemID) OVER (ORDER BY StockItemName) AS NextStockItemID,    
    -- Педыдущий ID товара
    LAG(StockItemID) OVER (ORDER BY StockItemName) AS PrevStockItemID,    
    -- Название товара на 2 строки выше (если нет — "No items")
    -- LAG с 3 аргументами: (выражение, смещение, значение по умолчанию)
    LAG(StockItemName, 2, 'No items') OVER (ORDER BY StockItemName) AS ItemNameTwoRowsAbove,
    -- 30 групп по весу (NTILE)
    NTILE(30) OVER (ORDER BY TypicalWeightPerUnit) AS WeightGroup
FROM Warehouse.StockItems
ORDER BY StockItemName;

/*
5. По каждому сотруднику выведите последнего клиента, которому сотрудник что-то продал.
   В результатах должны быть ид и фамилия сотрудника, ид и название клиента, дата продажи, сумму сделки.
*/

WITH InvoiceTotals AS (    
    SELECT InvoiceID, SUM(Quantity * UnitPrice) AS InvoiceTotal
    FROM Sales.InvoiceLines
    GROUP BY InvoiceID
),
RankedInvoices AS (    
    SELECT 
        i.SalespersonPersonID,
        i.CustomerID,
        i.InvoiceDate,
        it.InvoiceTotal,
        ROW_NUMBER() OVER (PARTITION BY i.SalespersonPersonID ORDER BY i.InvoiceDate DESC, i.InvoiceID DESC) AS rn
    FROM Sales.Invoices i
    JOIN InvoiceTotals it ON i.InvoiceID = it.InvoiceID
)
SELECT 
    p.PersonID AS SalespersonID,
    p.FullName AS SalespersonName,
    c.CustomerID,
    c.CustomerName,
    ri.InvoiceDate AS SaleDate,
    ri.InvoiceTotal AS DealAmount
FROM RankedInvoices ri
JOIN Application.People p ON ri.SalespersonPersonID = p.PersonID
JOIN Sales.Customers c ON ri.CustomerID = c.CustomerID
WHERE ri.rn = 1
ORDER BY p.PersonID;

/*
6. Выберите по каждому клиенту два самых дорогих товара, которые он покупал.
В результатах должно быть ид клиета, его название, ид товара, цена, дата покупки.
*/

WITH RankedLines AS (
    SELECT 
        i.CustomerID,
        il.StockItemID,
        il.UnitPrice,
        i.InvoiceDate,
        ROW_NUMBER() OVER (
            PARTITION BY i.CustomerID, il.StockItemID
            ORDER BY il.UnitPrice DESC, i.InvoiceDate DESC
        ) AS rn
    FROM Sales.InvoiceLines il
    JOIN Sales.Invoices i ON il.InvoiceID = i.InvoiceID
),
TopCustomerProducts AS (
    SELECT 
        CustomerID,
        StockItemID,
        UnitPrice,
        InvoiceDate,
        ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY UnitPrice DESC, InvoiceDate DESC) AS PriceRank
    FROM RankedLines
    WHERE rn = 1  -- только самая дорогая покупка каждого товара
)
SELECT 
    c.CustomerID,
    c.CustomerName,
    tcp.StockItemID,
    tcp.UnitPrice,
    tcp.InvoiceDate
FROM TopCustomerProducts tcp
JOIN Sales.Customers c ON tcp.CustomerID = c.CustomerID
WHERE tcp.PriceRank <= 2
ORDER BY c.CustomerID, tcp.PriceRank;

Опционально можете для каждого запроса без оконных функций сделать вариант запросов с оконными функциями и сравнить их производительность. 