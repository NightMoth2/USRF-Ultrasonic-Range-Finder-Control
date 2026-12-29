//==============================================================================================
// Copilot comment: This file stores, summarises, analyses, saves, and loads sonar measurements.
//==============================================================================================
// File:   SDB_01.BAS
// Author: NightMoth
// Created on 21 JUNE 2025, 23:46
// Finished on 23 JUNE 2025, 10:53
// 
// SDB - "Sonar Data Base"
//
// Sonar data is angle-distance pairs: sensor orientation angle and
// distance to an obstacle deteced
// 
// Raw sonar data stored in mxn array SDB_ADG ("Angle-Distance Grid")
// Summarised sonar data stored in mx3 array SDB_SDT ("Sonar Data Table")
// Also there are two auxilary arrays:
//  - SDB_ASPACE (linspace of discrete angle values) - 1xm array
//  - SDB_DSPACE (linspace of discrete distance values) - 1xn array
// And two arrays to store selected row or column from SDB_ADG:
//  - SDB_ADGRow 1xm array
//  - SDB_ADGCol nx1 array  
//
// SDB_ADG ("Angle-Distance" Grid) details:
// - Each row index corresponds to an index of discrete angle value (angle of sensor orientation)
// - Each column index  corresponds to an index discrete distance value (detected distance to an obstacle)
// - Indexes of angles and distances related to their values in SDB_ASPACE and SDB_DSPACE
// - Each element stores quantity of detections
// For example:
// - SDB_ADG[25,100] = 0 means that there was no detection at angle with idx=25 at distance with idx=100
// - SDB_ADG[30,120] = 1 means that there was one detection at angle with idx=30 at distance with idx=120
// - SDB_ADG[45,200] = 2 means that there was two detections at angle with idx=45 at distance with idx=200
// - value of angle with idx = 25 is in SDB_ASPACE[0,25], distance value with idx = 200 
//   is in SDB_ASPACE[0,200], etc.
//
// SDB_SDT ("Sonar Data Table") details:
// - Each row index corresponds to an index of discrete angle value (angle of sensor orientation)
// - Indexes of angles related to their values are in SDB_ASPACE
// - 1st column - angle values (same as in SDB_ASPACE)
// - 2nd column - averaged distance values
// - 3rd column - detection confidence (0 - no detection, 1 - at least one detection, >1 - increased 
//   confidence)
//
// Instructions:
// in main program 
// - initialise ADG, 
// - define A and D linspaces (by default linspace A is ADG row indexes, linspace D is column indexes) 
// - initialise SDT,
// - Get sensor data into ADG, 
// - summarise ADG data into SDT
// - analyse SDT data
// - update radar screen with raw ADG data or with summarised or analysed data from SDT
//   ar will
// - save/load ADG and SDT data to text file at will
//
// Call SDB_initADG(m,n)
// {Optional procedure to define SDB_ASPACE[1,m]}
// {Optional procedure to define SDB_DSPACE[1,n]}
// Call SDB_initSDT(m)
// {Get sensor data}
// Call SDB_updSDTfromADG()
// Call SDB_analyseSDT()
//
//
//==============================================================================================
// For vector math uses functions from
// "GENERAL_01.BAS"
// For Logging and for GUI progress bar uses functions from these files
// "SNR_01.BAS"
// "LOGGING_01.BAS"
//==============================================================================================
Sub SDB_initADG(m,n)

    // Updated on 2025-06-23, 11:49
    //
    // Initialise sonar Angle-Distance Grid
    // Creates:
    // - Global array SDB_ADG, size m x n   (stores sonar raw data)
    // - Global array SDB_ASPACE, size 1 x m    (stores values of discrete angles)
    // - Global array SDB_DSPACE, size 1 x n    (stores values of discrete distance)
    // - Global array SDB_ADGRow, size 1 x n    (stores copy of selected ADG row)
    // - Global array SDB_ADGCol, size m x 1    (stores copy of selected ADG column)
    // and two service arrays to perform matrix "select" operations
    // - SDB_A_nx1, size n x 1  (all elements are zero instead of col idx to select)
    // - SDB_A_1xm, size 1 x m  (all elements are zero instead of row idx to select)  
    //
    // Arguments:
    // m - quantity of discrete angles
    // n - quantity of discrete distances
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_initADG(m,n)")
    Call LOG_write("Argument: m = " + ToString(m))
    Call LOG_write("Argument: m = " + ToString(n))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    // GRID
    Dim SDB_ADG[m,n]
    mConstant SDB_ADG,0
        
    // Defaul linspaces for grid rows and columns
    // (not making two grids as im Octave or matlab, linspaces only)
    // Can be re-defined in main program
    // By default each linspace point correspons to the grid's indexes
    Dim SDB_ASPACE[1,m]
    // default values:
    for i = 0 to m-1
        SDB_ASPACE[0,i] = i
    next
    
    Dim SDB_DSPACE[1,n]
    // default values:
    for j = 0 to n-1
        SDB_DSPACE[0,j] = j
    next
       
    // To store content of one of ADG column
    Dim SDB_ADGCol[m,1]
    // Copilot comment: This call resets SDB_ADG instead of SDB_ADGCol; verify the intended initialization.
    // Fixed 2026-12-29
    mConstant SDB_ADGCol,0
    
    // To store content of one of ADG row
    Dim SDB_ADGRow[1,n]
    // Copilot comment: This call resets SDB_ADG instead of SDB_ADGRow; verify the intended initialization.
    // Fixed 2026-12-29
    mConstant SDB_ADGRow,0 
    
    // Service arrays for row/column selection
    Dim SDB_A_nx1[n,1]          // Columns
    mConstant SDB_A_nx1,0
    
    Dim SDB_A_1xm[1,m]          // Rows
    mConstant SDB_A_1xm,0
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SDB_initADG(m,n)")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SDB_initSDT(m)

    // Updated on 2025-06-23, 11:49
    //
    // Initialise Sonar Data Table
    //
    // Call this function AFTER SDB_initADG() and AFTER manual SDB_ASPACE initialised
    // (SDB_ASPACE default values initialised in SDB_initADG())
    //
    // Creates:
    // - Global array SDB_SDT, size m x 3   (stores sonar summarised data)
    //
    // Arguments:
    // m - quantity of discrete angles. Must be the same as for SDB_ADG
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_initSDT(m)")
    Call LOG_write("Argument: m = " + ToString(m))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    Dim SDB_SDT[m,3]    // |Angle,deg|avDist,mm|Confidence|
    mConstant SDB_SDT, 0
    
    // Angles
    for i = 0 to m-1
    
        SDB_SDT[i,0] = SDB_ASPACE[0,i]
        
    next
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SDB_initSDT(m)")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    
Return
//==============================================================================================
Sub SDB_printADG()

    // Updated on 2025-06-23, 11:49
    //
    // Prints content of SDB_ADG on terminal screen
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_printADG()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    m = MaxDim(SDB_ADG,1)
    n = MaxDim(SDB_ADG,2)
    
    for i = 0 to m-1
    
        for j = 0 to n-1
        
            Print SDB_ADG[i,j];
        
        next
    
        Print CrLF()
    
    next
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SDB_printADG()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SDB_printSDT()

    // Updated on 2025-06-23, 11:49
    //
    // Prints content of SDB_SDT on terminal screen
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_printSDT()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
 
    m = MaxDim(SDB_SDT,1)
    n = MaxDim(SDB_SDT,2)
    
    for i = 0 to m-1
    
        for j = 0 to n-1
        
            Print SDB_SDT[i,j];
        
        next
    
        Print CrLF()
    
    next
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SDB_printSDT()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SDB_printASPACE()

    // Updated on 2025-06-23, 11:49
    //
    // Prints content of SDB_ASPACE on terminal screen
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_printASPACE()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    m = MaxDim(SDB_ASPACE,2)
    
    for i = 0 to m-1
           
        Print SDB_ASPACE[0,i];
   
    next
    
    Print CrLF()
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("END: SDB_printASPACE()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SDB_printDSPACE()

    // Updated on 2025-06-23, 11:49
    //
    // Prints content of SDB_DSPACE on terminal screen
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_printDSPACE()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    n = MaxDim(SDB_DSPACE,2)
    
    for j = 0 to n-1
           
        Print SDB_DSPACE[0,j];
   
    next
    
    Print CrLF()
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SDB_printDSPACE()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SDB_printADGRow()

    // Updated on 2025-06-23, 11:49
    //
    // Prints content of SDB_ADGRow on terminal screen
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_printADGRow()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    n = MaxDim(SDB_ADGRow,2)
    
    for j = 0 to n-1
           
        Print SDB_ADGRow[0,j];
   
    next
    
    Print CrLF()
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SDB_printADGRow()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SDB_printADGCol()

    // Updated on 2025-06-23, 11:49
    //
    // Prints content of SDB_ADGCol on terminal screen
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_printADGCol()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    m = MaxDim(SDB_ADGCol,1)
    
    for i = 0 to m-1
           
        Print SDB_ADGRow[m,i] + CrLF();
   
    next
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SDB_printADGCol()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    
Return
//==============================================================================================
Sub SDB_getADGRow(rIdx)

    // Updated on 2025-06-23, 11:49
    //
    // Copies row of SDB_ADG grid with row index = rIdx into SDB_ADGRow array
    //
    // using matrix miltplication
    // A_1xm X ADG(mxn) = ADGRow(1xn)
    // element A_1xm[0,rIdx] = 1. All other elemets are  zero
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_getADGRow(rIdx)")
    Call LOG_write("Argument: rIdx = " + ToString(rIdx))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    
    mConstant SDB_A_1xm,0
    SDB_A_1xm[0,rIdx] = 1
    mMultiply SDB_A_1xm,SDB_ADG,SDB_ADGRow
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SDB_getADGRow(rIdx)")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SDB_getADGCol(cIdx)


    // Updated on 2025-06-23, 11:49
    //
    // Copies column of SDB_ADG grid with col index = cIdx into SDB_ADGCol array
    //
    // using matrix miltplication
    // ADG(mxn) x A_nx1 = ADGCol(mx1)
    // element A_nx1[0,cIdx] = 1. All other elemets are  zero
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_getADGCol(cIdx)")
    Call LOG_write("Argument: cIdx = " + ToString(cIdx))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    
    mConstant SDB_A_nx1,0
    SDB_A_nx1[cIdx,0] = 1
    mMultiply SDB_ADG,SDB_A_mx1,SDB_ADGCol
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SDB_getADGCol(rIdx)")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SDB_getADGRowSum(rIdx)

    // Updated on 2025-06-23, 11:49
    //
    // Summ of elements in SDB_ADG row with index rIdx
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_getADGRowSum(rIdx)")
    Call LOG_write("Argument: rIdx = " + ToString(rIdx))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    // Get row 
    Call SDB_getADGRow(rIdx)
    // Get sum
    rowSum = mSum(SDB_ADGRow)
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FRETURN: " + ToString(rowSum)
    Call LOG_write("FEND: SDB_getADGRowSum(rIdx)")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  

Return rowSum
//==============================================================================================
Sub SDB_getADGColSum(cIdx)

    // Updated on 2025-06-23, 11:49
    //
    // Summ of elements in SDB_ADG column with index cIdx
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_getADGColSum(cIdx)")
    Call LOG_write("Argument: cIdx = " + ToString(cIdx))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    // Copy column
    Call SDB_getADGCol(cIdx)
    // Get sum
    colSum = mSum(SDB_ADGCol)
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FRETURN: " + ToString(colSum)
    Call LOG_write("FEND: SDB_getADGColSum(cIdx)")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return colSum
//==============================================================================================
Sub SDB_getIdxByVal(dimention,val)

    // Updated on 2025-06-23, 11:49
    //
    // This function will find index of a value in linspace arrays that is closest to val
    // if dimension == 1 it will look for index in SDB_ASPACE (corresponds to SDB_ADG row idx)
    // if dimension == 2 it will look for index in SDB_DSPACE (corresponds to SDB_ADG col idx)
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_getIdxByVal(dimention,val)")
    Call LOG_write("Argument: dimention = " + ToString(dimention))
    Call LOG_write("Argument: val = " + ToString(val))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    if dimention == 1   // fing ADG row idx
    
        // Copy row linspace into temporal array
        m = MaxDim(SDB_ASPACE,2)
        Dim SDB_tempArr[1,m] 
        mCopy SDB_ASPACE,SDB_tempArr
        
        // make array of same size with each elemet = val
        Dim SDB_subArr[1,m]
        mConstant SDB_subArr, val
                    
    elseif dimention == 2   // find ADG col idx
    
        // Copy col linspace into temporal array
        n = MaxDim(SDB_DSPACE,2)
        Dim SDB_tempArr[1,n] 
        mCopy SDB_DSPACE,SDB_tempArr
    
        // make array of same size with each elemet = val
        Dim SDB_subArr[1,n]
        mConstant SDB_subArr, val
         
    else
    
        // not sure what to do
    
    endif

    // Substract search value from linspace with values
    mSub SDB_subArr, SDB_tempArr
    
    // after subtraction, find the element with the minimum absolute value.
    // index of this element will be index of elemet with value closest to val
    tempMin = MaxFloat()
    idx = 0
    
    for i = 0 to MaxDim(SDB_tempArr,2)-1
    
        if Abs(SDB_tempArr[0,i]) <= tempMin
        
            tempMin = Abs(SDB_tempArr[0,i])
            idx = i
          
        endif
      
    next     
    
    // Clear temporal service arrays
    Dim SDB_tempArr[0]
    Dim SDB_subArr[0]
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FRETURN: " + ToString(idx)
    Call LOG_write("FEND: SDB_getIdxByVal(dimention,val)")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~     

Return idx
//==============================================================================================
Sub SDB_updSDTfromADG()

    // Updated on 2025-06-23, 11:49
    //
    // Summarise raw grid ADG data into sonar data table SDT
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_updSDTfromADG()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    
    m = MaxDim(SDB_ADG,1)
    n = MaxDim(SDB_ADG,2)
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    Call SNR_initProgSlider(0,m-1,0)
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
  
    // make transposed temp. array with discrete distance values
    Dim SDB_tempArr[1,n] 
    mCopy SDB_DSPACE,SDB_tempArr
    mTranspose SDB_tempArr,SDB_tempArrTrans
    
    //For each row in ADG (each discrete angle)
    for i = 0 to m-1

        // Find sum of elements in a row
        // (number of detections for current angle)
        // Copy data row into SDB_ADGRow array and row sum
        Call SDB_getADGRowSum(i)    // this function also copies selected row into SDB_ADGRow
        detNum = SDB_getADGRowSum__Result        

        // if there was at least one detection - proceed
        // in not - skip
        if detNum > 0
        
            // find average detected distance:
            // - find summ of detected distances 
            //   (sum of quantity of detections @some point*distance to this pointpoint)
            // - divide by total quantity of detections
            
            // Sum by vector-vector multiplication
            // 1xn x nx1 = 1x1
            mMultiply SDB_ADGRow,SDB_tempArrTrans,SDB_tempSum
            SDB_SDT[i,1] = SDB_tempSum[0,0]/detNum  // average velue
            SDB_SDT[i,2] = 1        // confidence
        
        
        else
           // Do nothing         
        endif
        
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        Call SNR_setProgSlider(i,0,m-1)
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
     
    next 

    // Clear temp data
    Dim SDB_tempArr[0] 
    Dim SDB_tempArrTrans[0]
    Dim SDB_tempSum[0]
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    Call SNR_hideProgSlider()
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SDB_updSDTfromADG()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 


Return
//==============================================================================================
Sub SDB_saveADG(fName)

    // Updated on 2026-06-22, 12:05
    // 
    // Write content of SDB_ADG grid to text file
    //
    // Arguments:
    //  - fName - file name
    //
    // Return: NONE

    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_saveADG(fName)")
    Call LOG_write("Argument: fName = " + ToString(fName))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
       
    ADG_FH = Filecreate(fName)
        
    m = MaxDim(SDB_ADG,1)  // number of angles
    n = MaxDim(SDB_ADG,2)  // number of distances
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~    
    Call SNR_initProgSlider(0,m-1,0)
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

    for i = 0 to m - 1
        For j = 0 to n - 1
            FileWrite(ADG_FH,ToString(SDB_ADG[i,j]) + ";")     
        next
        FileWrite(ADG_FH,CrLf())
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        Call SNR_setProgSlider(i,0,m-1)
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    next
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~     
    Call SNR_hideProgSlider()
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    
    FileClose(ADG_FH)
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("ADG data has been saved to " + ToString(fName))
    Call LOG_write("FEND: SDB_saveADG(fName)")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
         
Return
//==============================================================================================
Sub SDB_saveSDT(fName)

    // Updated on 2026-06-19, 20:01
    // 
    // Write content of SDB_SDT to text file
    //
    // Arguments:
    //  - fName - file name
    //
    // Return: NONE
    //
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_saveSDT(fName)")
    Call LOG_write("Argument: fName = " + ToString(fName))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    SDT_FH = Filecreate(fName)
        
    m =  MaxDim(SDB_SDT,1)  // number of angles
    n =  MaxDim(SDB_SDT,2)  // number of angles
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~    
    Call SNR_initProgSlider(0,m,0)
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

    for i = 0 to m - 1
        for j = 0 to n - 1        
            FileWrite(SDT_FH,ToString(SDB_SDT[i,j]) + ";")
        next     
        FileWrite(SDT_FH,CrLf())
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
        Call SNR_setProgSlider(i,0,m-1)
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    next
         
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~     
    Call SNR_hideProgSlider()
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    
    FileClose(SDT_FH)
        
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("SDT data has been saved to " + ToString(fName))
    Call LOG_write("FEND: SDB_saveSDT(fName)")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
         
Return
//==============================================================================================
Sub SDB_loadADG(fName)

    // Updated on 2026-06-18, 15:55
    // 
    // Read content of text file into SDB_ADG
    //
    // Arguments:
    //  - fName - file name
    //
    // Return: NONE
    //
    // Calls/depends on these functions/global variables
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_loadADG(fName)")
    Call LOG_write("Argument: fName = " + ToString(fName))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    

    
    m =  MaxDim(SDB_ADG,1)  // number of angles
    n =  MaxDim(SDB_ADG,2)  // number of distances    
        
    h = FileOpen(fName,fo_Read)
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~    
    Call SNR_initProgSlider(0,m,0)
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
        
    for i = 0 to m - 1
        For j = 0 to n - 1
            //Need trim, because sometimes it load CrLf?
            SDB_ADG[i,j] = ToNumber(TRIM(FileReadField(h,";")))
        next
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
        Call SNR_setProgSlider(i,0,m-1)
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    next
        
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~     
    Call SNR_hideProgSlider()
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    
    FileClose(h)

    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("File has been loaded")
    Call LOG_write("FEND: SDB_loadADG(fName)")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SDB_loadSDT(fName)

    // Updated on 2026-06-18, 15:55
    // 
    // Read content of text file into SDB_SDT
    //
    // Arguments:
    //  - fName - file name
    //
    // Return: NONE
    //
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_loadSDT(fName)")
    Call LOG_write("Argument: fName = " + ToString(fName))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    
    m =  MaxDim(SDB_SDT,1)  // number of angles
    n =  MaxDim(SDB_SDT,2)  // number of distances
        
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~    
    Call SNR_initProgSlider(0,m,0)
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
        
    h = FileOpen(fName,fo_Read)
        
    for i = 0 to m - 1
        For j = 0 to n - 1
            //Need trim, because sometimes it load CrLf?
            SDB_SDT[i,j] = ToNumber(TRIM(FileReadField(h,";")))
        next
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
        Call SNR_setProgSlider(i,0,m-1)
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    next
        
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~     
    Call SNR_hideProgSlider()
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
     
    FileClose(h)

    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("File has been loaded")
    Call LOG_write("FEND: SDB_loadSDT(fName)")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SDB_checkEarlyDetection(ang, dist, devAng, devDist, shiftX, shiftY, distCoefMin, distCoefMax)

    // Last edited: 2025-06-24, 13:15
    //
    // This function will check wether it was early detection recorded in SDB_SDT
    // for given detection angle-distance pair.
    //
    // HC-SR04 Ultrasonic sensor detection sector is 15-30deg. It means that it can detect an obstacle 
    // at angles up to +/-15deg its heading. Therefore any obstacle detected inside this 
    // sector will be recorded as if it is at sensor direction angle.
    // So each detected obstacle may has its early detected "mirror" image within detection sector.
    // This function will check wether it was early detection recorded in SDB_SDT
    // for given detection angle-distance pair.
    //
    // - ang - deg rho, given angle
    // - dist - given distance
    // - devAng - deg, angle between sonar direction and the edges of detection sector
    // - devDist - mm, accuracy of the distance measurement
    // - shiftX - mm, disolacement of sensor RX and TX modules from its center along x axis
    // - shiftY - mm, disolacement of sensor RX and TX modules from its center along y axis
    // - distCoefMin - coef for tuning early detections range
    // - distCoefMax - coef for tuning early detections range
    //
    // Return: 
    // - TRUE|FALSE (True - early detection found, False - not found)
    //
    // Calls/depends on these functions/global variables
    // SDB_SDT
    // "LOGGING_01.BAS": LOG_write()
    // "GENERAL_01.BAS" GEN_rvtD()
    // "GENERAL_01.BAS" GEN_rvtA()
    // "SDB_01.BAS": SDB_getIdxByVal()

    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_checkEarlyDetection()")
    Call LOG_write("Argument: ang = " + ToString(ang))
    Call LOG_write("Argument: dist = " + ToString(dist))
    Call LOG_write("Argument: devAng = " + ToString(devAng))
    Call LOG_write("Argument: devDist = " + ToString(devDist))
    Call LOG_write("Argument: shiftX = " + ToString(shiftX))
    Call LOG_write("Argument: shiftY = " + ToString(shiftY))
    Call LOG_write("Argument: distCoefMax = " + ToString(distCoefMin))
    Call LOG_write("Argument: distCoefMax = " + ToString(distCoefMax))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  

    // Vector to possible early detection (at ang' =  ang + devAng "+ shifts") 
    Call GEN_rvtD(ang,dist,devAng,shiftX,shiftY)
    dist_prime = GEN_rvtD__Result
    Call GEN_rvtA(ang,dist,devAng,shiftX,shiftY)
    ang_prime = GEN_rvtA__Result    
                   
    // Find index of ang' in sonar data
    Call SDB_getIdxByVal(1,ang_prime)
    i_prime = SDB_getIdxByVal__Result  
                
    // Find allowed range for dist_prime
    dist_prime_min = (dist_prime - distCoefMin*devDist)
    dist_prime_max = (dist_prime + distCoefMax*devDist)        
           
    // Check wether it was earcly detection @ang' between dist'_min and dist'_max
    // Increase detection confidence of detected obstackle if it was it's mirror image       
    if SDB_SDT[i_prime,1] >=dist_prime_min AND SDB_SDT[i_prime,1] <= dist_prime_max
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        Call LOG_write("Early detection found!")
        Call LOG_write("FRETURN: TRUE")  
        Call LOG_write("FEND: SDB_checkEarlyDetection()")
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        Return TRUE
    else
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        Call LOG_write("Nothing found...")
        Call LOG_write("FRETURN: FALSE")  
        Call LOG_write("FEND: SDB_checkEarlyDetection()")
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    
        Return FALSE
    endif
    
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    Call LOG_write("FRETURN: FALSE")  
    Call LOG_write("FEND: SDB_checkEarlyDetection()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

Return FALSE
//==============================================================================================
Sub SDB_analyseSDT6(minAng, maxAng, minDist, maxDist, devAng, devDist, shiftX, shiftY, rDistCoefMin,rDistCoefMax, lDistCoefMin,lDistCoefMax)

    // Last edited: 2025-06-24, 13:15
    //
    // Version 6
    // - Checking both left and right deviation angles
    // - calls SDB_checkEarlyDetection()
    // - new arguments
    // Version 5
    // - only one sweep through data
    // Version 4
    // - only right edge and coordinate shift to RX module considered
    //   (best performance according to experiments)
    //
    // This function will analyse averaged sonar data
    // stored in a global array SDB_STD ("Sonar Data Base - Sonar Data Table") 
    // that this function can access.
    //
    // HC-SR04 Ultrasonic sensor detection sector is 15-30deg. It means that it can detect an obstacle 
    // at angles up to +/-15deg its heading. Therefore any obstacle detected inside this 
    // sector will be recorded as if it is at sensor direction angle.
    // So each detected obstacle may has its early detected "mirror" image within detection sector.
    // This function will check for early deections at the edges of sensor detection sector,
    // and update confidence of detections accordingly.
    //
    // - minAng - deg, min. sensor heading angle to include into analysis
    // - maxAng - deg, max. sensor angle to include into analysis
    // - minDist - mm, min. distance to include into analysis
    // - maxDist - mm, max. distance to include into analysis
    // - devAng - deg, angle between sonar direction and the edges of detection sector
    // - devDist - mm, accuracy of the distance measurement
    // - shiftX - mm, disolacement of sensor RX and TX modules from its center along x axis
    // - shiftY - mm, disolacement of sensor RX and TX modules from its center along y axis
    // - rDistCoefMin - coef for tuning right early detections range min dist
    // - rDistCoefMax - coef for tuning right early detections range max dist
    // - lDistCoefMin - coef for tuning left early detections range min dist
    // - lDistCoefMax - coef for tuning left early detections range max dist
    //
    // Pseudocode:
    // Pseudocode is:
    //
    // SDT (Sonar data table)
    // m rows and 3 columns
    // Column 0 - "Angle, deg" - column with discrete sensor orientation angles
    // Column 1 - "Dist, mm" - column with distances to an obstacle detected for each angle
    // Column 2 - "Confidence" - column with confidence level of detection for each angle (0 - no detection) 
    //
    // // for each row in SDT
    // for i = 0 to m-1
    //  // For row with index i check wether it was an obstacle detected
    //  if SDT(i,2) > 0     // if detection confidence level >0 
    //      // Check right edge of detection sector
    //          // find value of right edge angle: 
    //          angRight = SDT(i,0) - devAng;
    //      
    //          // find idxRight - index of a row with angle equal or closest to angRight 
    //          // such that SDT(idxRight,1) ~= angRight
    //          idxRight = findIdxByAng(angRight)   // function to find index of a row with angle equal or closest to angRight
    //          
    //          // For row with index = idxRight check wether it was aother obstacle detected at same distance as for row i, 
    //          // but within +/- distDev
    //          if SDT(idxRight,2)>SDT(i,2)-distDev AND SDT(idxRight,2)<SDT(i,2)+distDev
    //              // increase confidence level for current detection
    //              SDT(i,2)++
    //          endif
    //      // Same for left edge of detection sector
    //          // find value of left edge angle: 
    //          angRight = SDT(i,0) + devAng;
    //      
    //          // find idxLeft - index of a row with angle equal or closest to angRight 
    //          // such that SDT(idxLeft,1) ~= angLeft
    //          idxLeft = findIdxByAng(angLeft)   // function to find index of a row with angle equal or closest to angRight
    //          
    //          // For row with index = idxLeft check wether it was aother obstacle detected at same distance as for row i, 
    //          // but within +/- distDev
    //          if SDT(idxLeft,1)>SDT(i,1)-distDev AND SDT(idxLeft,1)<SDT(i,1)+distDev
    //              // increase confidence level for current detection
    //              SDT(i,2)++
    //          endif
    //   endif
    // endfor   

end for
    //
    // Return: NONE
    //
    // Calls/depends on these functions/global variables
    // SDB_SDT
    // "LOGGING_01.BAS": LOG_write()
    // "SDB_01.BAS": SDB_getIdxByVal()
    // "SDB_01.BAS": SDB_checkEarlyDetection()
    // "SNR_01.BAS": SNR_initProgSlider()
    // "SNR_01.BAS": SNR_setProgSlider()
    // "SNR_01.BAS": SNR_hideProgSlider()

    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_analyseSDT6()")
    Call LOG_write("Argument: minAng = " + ToString(minAng))
    Call LOG_write("Argument: maxAng = " + ToString(maxAng))
    Call LOG_write("Argument: minDist = " + ToString(minDist))
    Call LOG_write("Argument: maxDist = " + ToString(maxDist))
    Call LOG_write("Argument: devAng = " + ToString(devAng))
    Call LOG_write("Argument: devDist = " + ToString(devDist))
    Call LOG_write("Argument: shiftX = " + ToString(shiftX))
    Call LOG_write("Argument: shiftX = " + ToString(shiftY))
    Call LOG_write("Argument: rDistCoefMax = " + ToString(rDistCoefMin))
    Call LOG_write("Argument: rDistCoefMax = " + ToString(rDistCoefMax))
    Call LOG_write("Argument: lDistCoefMax = " + ToString(lDistCoefMin))
    Call LOG_write("Argument: lDistCoefMax = " + ToString(lDistCoefMax))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  

    // num of rows in SDB_SDT 
    m = MaxDim(SDB_SDT,1)           
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    Call LOG_write("m (discrete angles qty) = " + ToString(m))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        
    startAng = minAng
    endAng = maxAng   
    // index of start angle
    Call SDB_getIdxByVal(1,startAng)
    idxStart = SDB_getIdxByVal__Result    
    // index of end angle
    Call SDB_getIdxByVal(1,endAng)
    idxEnd = SDB_getIdxByVal__Result    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    Call LOG_write("Checking each angle index i from " + ToString(idxStart) + " to " + ToString(idxEnd))
    Call LOG_write("Corresponding discrete angles(deg.) from " + ToString(SDB_ASPACE[0,idxStart]) + " to " + ToString(SDB_ASPACE[0,idxEnd])) 
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~    
    Call SNR_initProgSlider(0,m,0)
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
        
    // For each discrete angle
    for i = idxStart to idxEnd
    
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ 
        Call LOG_write("i = " + ToString(i) + ", ang = " + ToString(SDB_ASPACE[0,i]))
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ 
     
        // Distance to an obstacle detected at this angle
        obstDist = SDB_SDT[i,1]        
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        Call LOG_write("distance to an obstacle = " + ToString(obstDist))
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        
        // Check only detections in sensor working range
        if obstDist >= minDist AND obstDist <= maxDist
        
            // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
            Call LOG_write("obstacle is in range. Checking for early detection...")
            // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ ~            
            currAng = SDB_SDT[i,0]
            
            //Call SDB_checkEarlyDetection(ang, dist, devAng, devDist, shiftX, shiftY, distCoefMin, distCoefMax)
            // Check right edge
            Call SDB_checkEarlyDetection(currAng, obstDist, -devAng, devDist, shiftX, shiftY, rDistCoefMin, rDistCoefMax)
            earlyDetectR = SDB_checkEarlyDetection__Result
            // Check left edge
            Call SDB_checkEarlyDetection(currAng, obstDist, +devAng, devDist, shiftX, shiftY, lDistCoefMin, lDistCoefMax)
            earlyDetectL = SDB_checkEarlyDetection__Result

            if earlyDetectR             
                // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
                Call LOG_write("Increasing detection confidence (confirmed on right edge)!")
                // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  
                SDB_SDT[i,2]++                
            endif
            
            if earlyDetectL             
                // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
                Call LOG_write("Increasing detection confidence (confirmed on left edge)!")
                // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  
                SDB_SDT[i,2]++                
            endif
        else
            // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
            Call LOG_write("Detected distance is not in range. Skipping")
            // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        endif
               
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        Call SNR_setProgSlider(i,0,m-1)
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
          
    // end checking angles                      
    next
  
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call SNR_hideProgSlider()
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
  
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    Call LOG_write("FEND: SDB_analyseSDT6()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

Return
//==============================================================================================
Sub SDB_analyseSDT7(minAng, maxAng, minDist, maxDist, devAng, devDist, shiftX, shiftY, distCoefMin,distCoefMax)

    // Last edited: 2025-06-24, 13:15
    //
    // Version 7
    // - Same as Ver 6 biy checks only one deviation angle
    // Version 6
    // - Checking both left and right deviation angles
    // - calls SDB_checkEarlyDetection()
    // - new arguments
    // Version 5
    // - only one sweep through data
    // Version 4
    // - only right edge and coordinate shift to RX module considered
    //   (best performance according to experiments)
    //
    // This function will analyse averaged sonar data
    // stored in a global array SDB_STD ("Sonar Data Base - Sonar Data Table") 
    // that this function can access.
    //
    // HC-SR04 Ultrasonic sensor detection sector is 15-30deg. It means that it can detect an obstacle 
    // at angles up to +/-15deg its heading. Therefore any obstacle detected inside this 
    // sector will be recorded as if it is at sensor direction angle.
    // So each detected obstacle may has its early detected "mirror" image within detection sector.
    // This function will check for early deections at the edges of sensor detection sector,
    // and update confidence of detections accordingly.
    //
    // - minAng - deg, min. sensor heading angle to include into analysis
    // - maxAng - deg, max. sensor angle to include into analysis
    // - minDist - mm, min. distance to include into analysis
    // - maxDist - mm, max. distance to include into analysis
    // - devAng - deg, angle between sonar direction and the edges of detection sector
    // - devDist - mm, accuracy of the distance measurement
    // - shiftX - mm, disolacement of sensor RX and TX modules from its center along x axis
    // - shiftY - mm, disolacement of sensor RX and TX modules from its center along y axis
    // - distCoefMin - coef for tuning early detections range
    // - distCoefMax - coef for tuning early detections range
    //
    // Return: NONE
    //
    // Calls/depends on these functions/global variables
    // SDB_SDT
    // "LOGGING_01.BAS": LOG_write()
    // "SDB_01.BAS": SDB_getIdxByVal()
    // "SDB_01.BAS": SDB_checkEarlyDetection()
    // "SNR_01.BAS": SNR_initProgSlider()
    // "SNR_01.BAS": SNR_setProgSlider()
    // "SNR_01.BAS": SNR_hideProgSlider()

    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SDB_analyseSDT7()")
    Call LOG_write("Argument: minAng = " + ToString(minAng))
    Call LOG_write("Argument: maxAng = " + ToString(maxAng))
    Call LOG_write("Argument: minDist = " + ToString(minDist))
    Call LOG_write("Argument: maxDist = " + ToString(maxDist))
    Call LOG_write("Argument: devAng = " + ToString(devAng))
    Call LOG_write("Argument: devDist = " + ToString(devDist))
    Call LOG_write("Argument: shiftX = " + ToString(shiftX))
    Call LOG_write("Argument: shiftX = " + ToString(shiftY))
    Call LOG_write("Argument: distCoefMax = " + ToString(distCoefMin))
    Call LOG_write("Argument: distCoefMax = " + ToString(distCoefMax))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  

    // num of rows in SDB_SDT 
    m = MaxDim(SDB_SDT,1)           
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    Call LOG_write("m (discrete angles qty) = " + ToString(m))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        
    startAng = minAng
    endAng = maxAng   
    // index of start angle
    Call SDB_getIdxByVal(1,startAng)
    idxStart = SDB_getIdxByVal__Result    
    // index of end angle
    Call SDB_getIdxByVal(1,endAng)
    idxEnd = SDB_getIdxByVal__Result    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    Call LOG_write("Checking each angle index i from " + ToString(idxStart) + " to " + ToString(idxEnd))
    Call LOG_write("Corresponding discrete angles(deg.) from " + ToString(SDB_ASPACE[0,idxStart]) + " to " + ToString(SDB_ASPACE[0,idxEnd])) 
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~    
    Call SNR_initProgSlider(0,m,0)
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
        
    // For each discrete angle
    for i = idxStart to idxEnd
    
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ 
        Call LOG_write("i = " + ToString(i) + ", ang = " + ToString(SDB_ASPACE[0,i]))
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ 
     
        // Distance to an obstacle detected at this angle
        obstDist = SDB_SDT[i,1]        
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        Call LOG_write("distance to an obstacle = " + ToString(obstDist))
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        
        // Check only detections in sensor working range
        if obstDist >= minDist AND obstDist <= maxDist
        
            // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
            Call LOG_write("obstacle is in range. Checking for early detection...")
            // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  ~ ~ ~ ~ ~ ~ ~ ~ ~ ~            
            currAng = SDB_SDT[i,0]
            
            //Call SDB_checkEarlyDetection(ang, dist, devAng, devDist, shiftX, shiftY, distCoefMin, distCoefMax)
            // Check edge
            Call SDB_checkEarlyDetection(currAng, obstDist, devAng, devDist, shiftX, shiftY, distCoefMin, distCoefMax)
            earlyDetect = SDB_checkEarlyDetection__Result
  
            if earlyDetect            
                // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
                Call LOG_write("Increasing detection confidence !")
                // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  
                SDB_SDT[i,2]++                
            endif
        else
            // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
            Call LOG_write("Detected distance is not in range. Skipping")
            // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        endif
               
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
        Call SNR_setProgSlider(i,0,m-1)
        // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
          
    // end checking angles                      
    next
  
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call SNR_hideProgSlider()
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
  
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
    Call LOG_write("FEND: SDB_analyseSDT7()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

Return
