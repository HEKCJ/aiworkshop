/*------------------------------------------------------------------------
  File        : ItemEntity
  Purpose     : Business Entity for Item data access
  Syntax      : 
  Description : 
  Author(s)   : 
  Created     : Wed Dec 16 2026
  Notes       : 
----------------------------------------------------------------------*/

USING Progress.Lang.*.
USING OpenEdge.BusinessLogic.BusinessEntity.

BLOCK-LEVEL ON ERROR UNDO, THROW.

CLASS business.ItemEntity INHERITS BusinessEntity USE-WIDGET-POOL:
    
    /* Maximum total value (Onhand * Price) allowed for an item */
    VAR PRIVATE STATIC DECIMAL dMaxTotalValue = 6000.
    
    /* Include dataset definition */
    {business/ItemDataset.i}
    
    /* Define named buffer and data source */
    DEFINE BUFFER bItem FOR Item.
    DEFINE DATA-SOURCE srcItem FOR bItem.
    
    /*------------------------------------------------------------------------------
     Purpose: Constructor for ItemEntity
     Notes:
    ------------------------------------------------------------------------------*/
    CONSTRUCTOR PUBLIC ItemEntity():
        SUPER(DATASET dsItem:HANDLE).

        VAR HANDLE[1] hDataSourceArray = DATA-SOURCE srcItem:HANDLE.
        VAR CHARACTER[1] cSkipListArray = [""].
        
        /* Data Source for each table in dataset */
        THIS-OBJECT:ProDataSource = hDataSourceArray.
        /* Skip-list entry for each table in dataset */
        THIS-OBJECT:SkipList = cSkipListArray.
    END CONSTRUCTOR.
    
    /*------------------------------------------------------------------------------
     Purpose: Get item by item number
     Notes:
    ------------------------------------------------------------------------------*/
    METHOD PUBLIC LOGICAL GetItemByNumber(INPUT ipiItemNum AS INTEGER,
                                          OUTPUT DATASET dsItem):
        VAR CHARACTER cFilter.
        
        /* Build filter for item number */
        cFilter = "WHERE bItem.Itemnum = " + STRING(ipiItemNum).
        
        /* Read data using filter */
        THIS-OBJECT:ReadData(cFilter).
        
        /* Check if item was found */
        RETURN CAN-FIND(FIRST ttItem).
    END METHOD.
    
    /*------------------------------------------------------------------------------
     Purpose: Create item data
     Notes:
    ------------------------------------------------------------------------------*/
    METHOD PUBLIC VOID CreateItem(INPUT-OUTPUT DATASET dsItem):
        THIS-OBJECT:CreateData(DATASET dsItem BY-REFERENCE).
    END METHOD.
    
    /*------------------------------------------------------------------------------
     Purpose: Update item data
     Notes:
    ------------------------------------------------------------------------------*/
    METHOD PUBLIC VOID UpdateItem(INPUT-OUTPUT DATASET dsItem):
        THIS-OBJECT:UpdateData(DATASET dsItem BY-REFERENCE).
    END METHOD.
    
    /*------------------------------------------------------------------------------
     Purpose: Delete item data
     Notes:
    ------------------------------------------------------------------------------*/
    METHOD PUBLIC VOID DeleteItem(INPUT-OUTPUT DATASET dsItem):
        THIS-OBJECT:DeleteData(DATASET dsItem BY-REFERENCE).
    END METHOD.
    
    /*------------------------------------------------------------------------------
     Purpose: Validate item data
     Notes:   The price may not be zero, and the total value on hand
              (Onhand * Price) may not exceed dMaxTotalValue.
    ------------------------------------------------------------------------------*/
    METHOD PUBLIC LOGICAL ValidateItem(INPUT-OUTPUT DATASET dsItem,
                                       OUTPUT errorMessage AS CHARACTER):
        VAR LOGICAL isValid = TRUE.
        VAR DECIMAL dTotal.
        
        /* Find the first item in the dataset */
        FIND FIRST ttItem NO-ERROR.
        IF AVAILABLE ttItem THEN DO:
            IF ttItem.Price = 0 THEN DO:
                isValid = FALSE.
                errorMessage = "Price cannot be empty".
            END.
            ELSE DO:
                dTotal = ttItem.Onhand * ttItem.Price.
                IF dTotal > dMaxTotalValue THEN DO:
                    isValid = FALSE.
                    errorMessage = SUBSTITUTE("Total value onhand will be &1, should not be larger than &2",
                                              TRIM(STRING(dTotal, "->>>,>>>,>>9.99")),
                                              STRING(dMaxTotalValue)).
                END.
            END.
        END.
        
        RETURN isValid.
    END METHOD.

END CLASS.
