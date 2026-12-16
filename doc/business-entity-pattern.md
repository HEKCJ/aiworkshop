# ABL Business Entity Architecture Pattern

Condensed version of the ProjectGengar documentation. The working example is in `src/business/CustomerEntity.cls`, `src/business/EntityFactory.cls`, `src/business/CustomerDataset.i` and `src/CustomerWin.w`.

## Overview

The Business Entity pattern separates UI logic from database access in OpenEdge ABL:

| Layer | Responsibility | Rule |
|---|---|---|
| UI (windows) | User interaction and presentation | Never accesses database tables directly; calls entity methods with datasets |
| Business entity | Data access, business rules, validation | Inherits `OpenEdge.BusinessLogic.BusinessEntity`; obtained through `EntityFactory` |
| Database | Persistent storage | Only reached through data-sources attached to an entity |

## Key components

### EntityFactory (singleton)

One factory instance hands out one instance per entity, created on first use.

```abl
CLASS business.EntityFactory:
    VAR PRIVATE STATIC EntityFactory objInstance.
    VAR PRIVATE CustomerEntity objCustomerEntityInstance.

    CONSTRUCTOR PRIVATE EntityFactory():
    END CONSTRUCTOR.

    METHOD PUBLIC STATIC EntityFactory GetInstance():
        IF objInstance = ? THEN
            objInstance = NEW EntityFactory().
        RETURN objInstance.
    END METHOD.

    METHOD PUBLIC CustomerEntity GetCustomerEntity():
        IF objCustomerEntityInstance = ? THEN
            objCustomerEntityInstance = NEW CustomerEntity().
        RETURN objCustomerEntityInstance.
    END METHOD.
END CLASS.
```

### Dataset definition (`.i` include)

```abl
DEFINE TEMP-TABLE ttCustomer BEFORE-TABLE bttCustomer
    FIELD CustNum AS INTEGER INITIAL "0" LABEL "Cust Num"
    FIELD Name AS CHARACTER LABEL "Name"
    /* ... */
    INDEX CustNum IS PRIMARY UNIQUE CustNum ASCENDING.

DEFINE DATASET dsCustomer FOR ttCustomer.
```

- `BEFORE-TABLE` enables change tracking for updates.
- Fields and primary index mirror the database table.
- Entity and UI include the same file, so both use the same definition.

### Business entity class

```abl
CLASS business.CustomerEntity INHERITS BusinessEntity USE-WIDGET-POOL:
    {business/CustomerDataset.i}

    DEFINE DATA-SOURCE srcCustomer FOR Customer.

    CONSTRUCTOR PUBLIC CustomerEntity():
        SUPER(DATASET dsCustomer:HANDLE).

        VAR HANDLE[1] hDataSourceArray = DATA-SOURCE srcCustomer:HANDLE.
        VAR CHARACTER[1] cSkipListArray = [""].

        THIS-OBJECT:ProDataSource = hDataSourceArray.
        THIS-OBJECT:SkipList = cSkipListArray.
    END CONSTRUCTOR.
END CLASS.
```

Requirements: pass the dataset handle to `SUPER()`, assign one data-source per table to `ProDataSource`, and give `SkipList` the same length as the data-source array.

## CRUD operations

| Operation | Entity method | Parameter | Parent call |
|---|---|---|---|
| Read | `GetCustomerByNumber(ipiCustNum, OUTPUT DATASET dsCustomer)` | `OUTPUT DATASET`, **without** `BY-REFERENCE` | `ReadData(cFilter)` with a `WHERE ...` string |
| Create | `CreateCustomer(INPUT-OUTPUT DATASET dsCustomer)` | `BY-REFERENCE` | `CreateData(DATASET dsCustomer BY-REFERENCE)` |
| Update | `UpdateCustomer(INPUT-OUTPUT DATASET dsCustomer)` | `BY-REFERENCE` | `UpdateData(DATASET dsCustomer BY-REFERENCE)` |
| Delete | `DeleteCustomer(INPUT-OUTPUT DATASET dsCustomer)` | `BY-REFERENCE` | `DeleteData(DATASET dsCustomer BY-REFERENCE)` |

Read example:

```abl
METHOD PUBLIC LOGICAL GetCustomerByNumber(INPUT ipiCustNum AS INTEGER,
                                          OUTPUT DATASET dsCustomer):
    THIS-OBJECT:ReadData("WHERE Customer.CustNum = " + STRING(ipiCustNum)).
    RETURN CAN-FIND(FIRST ttCustomer).
END METHOD.
```

Update flow from the UI:

1. Fetch the record with `OUTPUT DATASET`.
2. Set `TEMP-TABLE ttCustomer:TRACKING-CHANGES = TRUE`.
3. Change the temp-table fields (or `DELETE ttCustomer` for a delete).
4. Call `ValidateCustomer(...)`; show the error message if it fails.
5. Call `UpdateCustomer(INPUT-OUTPUT DATASET dsCustomer BY-REFERENCE)`.

## Validation

Validation lives in the entity, not in the UI. It returns a LOGICAL plus a message the UI can show:

```abl
METHOD PUBLIC LOGICAL ValidateCustomer(INPUT-OUTPUT DATASET dsCustomer,
                                       OUTPUT errorMessage AS CHARACTER):
    VAR LOGICAL isValid = TRUE.
    FIND FIRST ttCustomer NO-ERROR.
    IF AVAILABLE ttCustomer AND ttCustomer.Name = "" THEN
        ASSIGN isValid      = FALSE
               errorMessage = "Customer name cannot be empty".
    RETURN isValid.
END METHOD.
```

Validate before every create and update.

## Multi-table entities

For an entity such as Order + OrderLine: one data-source per table, arrays sized to the number of tables in dataset order, and a `DATA-RELATION` in the dataset.

```abl
DEFINE DATASET dsOrder FOR ttOrder, ttOrderLine
    DATA-RELATION OrderLines FOR ttOrder, ttOrderLine
        RELATION-FIELDS(OrderNum, OrderNum).
```

```abl
VAR HANDLE[2] hDataSourceArray.
hDataSourceArray[1] = DATA-SOURCE srcOrder:HANDLE.
hDataSourceArray[2] = DATA-SOURCE srcOrderLine:HANDLE.
```

## Common pitfalls

1. **`BY-REFERENCE` on `OUTPUT DATASET` for reads.** It can cause handle mismatches. Use plain `OUTPUT DATASET dsCustomer`.
2. **Change tracking not enabled.** Without `TRACKING-CHANGES = TRUE` before the change, `UpdateData()` sees no changes.
3. **Data-source not assigned to `ProDataSource`.** Defining the data-source is not enough; assign it in the constructor.
4. **Database access from the UI.** Replace `FIND Customer ...` in a window with a call to the entity and read `ttCustomer`.
5. **No named buffers.** When code does access a table, define a named buffer (`DEFINE BUFFER bCustomer FOR Customer.`) and use it.

## Refactoring legacy code

1. Find direct `FIND`/`FOR EACH` on database tables in UI code, and validation spread over the UI.
2. Create `business/<Entity>Dataset.i` mirroring the table.
3. Create `business/<Entity>Entity.cls` inheriting `BusinessEntity`, with the constructor shown above.
4. Add an instance variable, a `Get<Entity>Entity()` getter and cleanup to `EntityFactory`.
5. Replace database access in the UI with entity calls that use `OUTPUT DATASET`.
6. Move validation into a `Validate<Entity>()` method on the entity.
7. Test step by step: read first, then create/update/delete, one window at a time.

## Benefits

- **Maintainability:** data access in one place, clear separation of concerns.
- **Reusability:** entities and validation shared across windows.
- **Testability:** business logic can be tested without the UI.
- **Consistency:** every window accesses data the same way.
- **Scalability:** new entities and multi-table relations follow the same template.
