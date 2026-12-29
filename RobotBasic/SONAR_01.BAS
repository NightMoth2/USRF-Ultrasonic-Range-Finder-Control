//==============================================================================================
// Copilot comment: This file contains radar-screen drawing and sonar progress-slider helpers.
//==============================================================================================
// Paint radar grids on screen
// Author: NightMoth
// Created on 1 JUNE 2025, 23:46
// Finished on 1 JUNE 2025, 10:53
//
// Necessary to define in main program:
// SCR_XW - terminal screen width in pixels
// SCR_YW - terminal screen height in pixels
// 
//==============================================================================================
Sub SNR_drawGrid_mm(lhx,lhy,majxmm,minxmm,majymm,minymm,pix_per_mm)
    
    // Updated on 2025-06-01, 22:32
    // Draws grid on terminal screen
    //
    // Arguments
    // - lhx - px lho, x coordinate of the upper-left corner
    // - lhy - px lho, y coordinate of the upper-left corner
    // - majxmm - mm, width between major x lines
    // - minxmm - mm, width between minor x lines
    // - majymm - mm, width between major y lines
    // - minymm - mm, width between minor y lines
    // - pix_per_mm - pixels per mm
               
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SNR_drawGrid_mm()")
    Call LOG_write("Argument: lhx = " + ToString(lhx))
    Call LOG_write("Argument: lhy = " + ToString(lhy))
    Call LOG_write("Argument: majxmm = " + ToString(majxmm))
    Call LOG_write("Argument: minxmm = " + ToString(minxmm))
    Call LOG_write("Argument: majymm = " + ToString(majymm))
    Call LOG_write("Argument: minymm = " + ToString(minymm))
    Call LOG_write("Argument: pix_per_mm = " + ToString(pix_per_mm))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  
    
    // define Grid parameters
    // -1 = default
    x = lhx        // x coordinate of the upper-left corner
    y = lhy        // y coordinate of the upper-left corner (leave room for the GUI)
    width = _SCR_XW    // as screen width
    height = _SCR_YW - 85 - lhy   // from lhy to screen bottom
    border_forecolor = -1
    border_backcolor = -1
    border_width = -1
    x_minor_line_freq = minxmm*pix_per_mm     
    x_major_line_freq = majxmm*pix_per_mm     
    y_minor_line_freq = minymm*pix_per_mm     
    y_major_line_freq = majymm*pix_per_mm    
    x_minor_line_width = -1
    x_major_line_width = -1
    y_minor_line_width = -1
    y_major_line_width = -1
    x_minor_line_color = -1
    x_major_line_color = -1
    y_minor_line_color = -1
    y_major_line_color = -1

    // put parameters into Data array
    data a_Specs; x, y, width, height, border_forecolor, border_backcolor, border_width
    data a_Specs; x_minor_line_freq, x_major_line_freq, y_minor_line_freq, y_major_line_freq
    data a_Specs; x_minor_line_width, x_major_line_width, y_minor_line_width, y_major_line_width
    data a_Specs; x_minor_line_color, x_major_line_color, y_minor_line_color, y_major_line_color
    
    // Grid
    mGraphPaper a_Specs
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SNR_drawGrid_mm()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  

Return
//==============================================================================================
Sub SNR_drawArk_mm(r_mm,pix_per_mm,centX_pix,centY_pix)

    // Updated on 2025-06-01, 22:38
    
    // Paint an arc on the terminal screen with the corresponding pixel-to-mm scale.
    //
    // Arguments
    // - r_mm - arc radius in mm
    // - pix_per_mm - pixels per mm
    // - centX_pix - px lho, x coordinate of the arc center
    // - centY_pix - px lho, y coordinate of the arc center
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SNR_drawArk_mm()")
    Call LOG_write("Argument: r_mm = " + ToString(r_mm))
    Call LOG_write("Argument: pix_per_mm = " + ToString(pix_per_mm))
    Call LOG_write("Argument: centX_pix = " + ToString(centX_pix))
    Call LOG_write("Argument: centY_pix = " + ToString(centY_pix))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  
    
    arkX1 =  Round(centX_pix - r_mm*pix_per_mm)
    arkX2 =  Round(centX_pix + r_mm*pix_per_mm)
    arkY1 =  Round(centY_pix - r_mm*pix_per_mm)
    arkY2 =  Round(centY_pix + r_mm*pix_per_mm)
    
    Arc arkX1, arkY1, arkX2, arkY2,0,Pi()
    
    xystring arkX1,centY_pix+20, r_mm,"mm"
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SNR_drawArk_mm()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  

Return
//==============================================================================================
Sub SNR_drawRadar(nArks,step_mm,pix_per_mm,centX_pix,centY_pix)

    // Draw a set of arcs to make the terminal screen resemble a radar screen.
    //
    // Arguments
    // - nArks - number of arcs to draw
    // - step_mm - mm, distance between adjacent arcs
    // - pix_per_mm - pixels per mm
    // - centX_pix - px lho, x coordinate of the center of all arcs
    // - centY_pix - px lho, y coordinate of the center of all arcs
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SNR_drawRadar()")
    Call LOG_write("Argument: nArks = " + ToString(nArks))
    Call LOG_write("Argument: step_mm = " + ToString(step_mm))
    Call LOG_write("Argument: pix_per_mm = " + ToString(pix_per_mm))
    Call LOG_write("Argument: centX_pix = " + ToString(centX_pix))
    Call LOG_write("Argument: centY_pix = " + ToString(centY_pix))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  

    for i = 1 to nArks    
        Call SNR_drawArk_mm(i*step_mm,pix_per_mm,centX_pix,centY_pix)    
    next
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SNR_drawRadar")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~  

Return
//==============================================================================================
Sub SNR_putLine_nlho_mm(distA_mm,headingA_nlho,distB_mm,headingB_nlho,lineWidth_mm,lCol)

    // Updated on 2026-06-17, 11:09
    // 
    // Draws a line on the radar screen
    //
    // Arguments:
    //  - distA_mm - mm, dist from radar to point A in mm
    //  - headingA_nlho - ang nlho, radar heading to point A
    //  - distB_mm - mm, dist from radar to point B in mm
    //  - headingB_nlho - ang nlho, radar heading to point B
    //  - lineWidth_mm - mm, width of line to draw in mm
    //  - lCol - line color
    //
    // Return: NONE
    //
    // Calls/depends on these functions/global variables
    // SNR_PIX_PER_MM
    // SNR_POSX_RHO
    // SNR_POSY_RHO
    // "GENERAL_01.BAS": GEN_nlhoAng2rhoAng()
    // "GENERAL_01.BAS": GEN_rho2lhoX
    // "GENERAL_01.BAS": GEN_rho2lhoY
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SNR_putLine_nlho_mm()")
    Call LOG_write("Argument: distA_mm = " + ToString(distA_mm))
    Call LOG_write("Argument: headingA_nlho = " + ToString(headingA_nlho))
    Call LOG_write("Argument: distB_mm = " + ToString(distB_mm))
    Call LOG_write("Argument: headingB_nlho = " + ToString(headingB_nlho))
    Call LOG_write("Argument: lineWidth_mm = " + ToString(lineWidth_mm))
    Call LOG_write("Argument: lCol = " + ToString(lCol))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

         // first calculate rho coordinates
         distA_px = distA_mm*_SNR_PIX_PER_MM
         distB_px = distB_mm*_SNR_PIX_PER_MM

         Call GEN_nlhoAng2rhoAng(headingA_nlho)
         headingA_rho = GEN_nlhoAng2rhoAng__Result
         
         Call GEN_nlhoAng2rhoAng(headingB_nlho)
         headingB_rho = GEN_nlhoAng2rhoAng__Result
         
         thetaA_rho = DtoR(headingA_rho)           // in radians
         thetaB_rho = DtoR(headingB_rho)           // in radians 
           
         XA_rho = CartX(distA_px,thetaA_rho) + _SNR_POSX_RHO
         YA_rho = CartY(distA_px,thetaA_rho) + _SNR_POSY_RHO
         XB_rho = CartX(distB_px,thetaB_rho) + _SNR_POSX_RHO
         YB_rho = CartY(distB_px,thetaB_rho) + _SNR_POSY_RHO
         
         // transform to lho (RB screen terminal) system
         Call GEN_rho2lhoX(XA_rho)
         XA = GEN_rho2lhoX__Result
         Call GEN_rho2lhoY(YA_rho)
         YA = GEN_rho2lhoY__Result
         
         Call GEN_rho2lhoX(XB_rho)
         XB = GEN_rho2lhoX__Result
         Call GEN_rho2lhoY(YB_rho)
         YB = GEN_rho2lhoY__Result
         
         lineWidth_px = lineWidth_mm*_SNR_PIX_PER_MM

    Line XA,YA,XB,YB,lineWidth_px,lCol
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SNR_putLine_nlho_mm()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SNR_putLine2(pvX1_mm,pvY1_mm,pvX2_mm,pvY2_mm,lineWidth_mm,lCol)

    // Updated on 2025-06-22, 22:43
    // 
    // Draws a line on the radar screen
    //
    // Arguments:
    //  - pvX1_mm - mm, x component of position vector from radar/robot to the line start (rho)
    //  - pvY1_mm - mm, y component of position vector from radar/robot to the line start (rho)
    //  - pvX2_mm - mm, x component of position vector from radar/robot to the line end (rho)
    //  - pvY2_mm - mm, y component of position vector from radar/robot to the line end (rho)
    //  - lineWidth_mm - mm, width of line to draw in mm
    //  - lCol - line color
    //
    // Return: NONE
    //
    // Calls/depends on these functions/global variables
    // SNR_PIX_PER_MM
    // SNR_POSX_RHO
    // SNR_POSY_RHO
    // "GENERAL_01.BAS": GEN_rho2lhoX
    // "GENERAL_01.BAS": GEN_rho2lhoY
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SNR_putLine2()")
    Call LOG_write("Argument: pvX1_mm = " + ToString(pvX1_mm))
    Call LOG_write("Argument: pvY1_mm = " + ToString(pvY1_mm))
    Call LOG_write("Argument: pvX2_mm = " + ToString(pvX2_mm))
    Call LOG_write("Argument: pvY2_mm = " + ToString(pvY2_mm))
    Call LOG_write("Argument: lineWidth_mm = " + ToString(lineWidth_mm))
    Call LOG_write("Argument: lCol = " + ToString(lCol))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    
         // convert to pixels, make coordinates with respect to origin ,convert to lho
         Call GEN_rho2lhoX(pvX1_mm*_SNR_PIX_PER_MM + _SNR_POSX_RHO)
         X1 = GEN_rho2lhoX__Result
         Call GEN_rho2lhoY(pvY1_mm*_SNR_PIX_PER_MM + _SNR_POSY_RHO)
         Y1 = GEN_rho2lhoY__Result
         Call GEN_rho2lhoX(pvX2_mm*_SNR_PIX_PER_MM + _SNR_POSX_RHO)
         X2 = GEN_rho2lhoX__Result
         Call GEN_rho2lhoY(pvY2_mm*_SNR_PIX_PER_MM + _SNR_POSY_RHO)
         Y2 = GEN_rho2lhoY__Result

         // line width in pixels
         lineWidth_px = lineWidth_mm*_SNR_PIX_PER_MM

        Line X1,Y1,X2,Y2,lineWidth_px,lCol
        
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SNR_putLine2()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

Return
//==============================================================================================
Sub SNR_putCircle_nlho_mm(dist_mm,ang_nlho,r_mm,fillCircle,crcCol)

    // Updated on 2026-06-17, 11:15
    // 
    // Draws a circle on the radar screen
    //
    // Arguments:
    //  - dist_mm - mm, dist from radar to the center of a circle
    //  - ang_nlho - radar heading to the center of a circle
    //  - r_mm - mm, radius of a circle in mm
    //  - fillCircle - 0 for not fill with color, 1 for fill with color
    //  - crcCol - color
    //
    // Return: NONE
    //
    // Calls/depends on these functions/global variables
    // SNR_PIX_PER_MM
    // SNR_POSX_RHO
    // SNR_POSY_RHO
    // "GENERAL_01.BAS": GEN_nlhoAng2rhoAng()
    // "GENERAL_01.BAS": GEN_rho2lhoX
    // "GENERAL_01.BAS": GEN_rho2lhoY
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SNR_putCircle_nlho_mm()")
    Call LOG_write("Argument: dist_mm = " + ToString(dist_mm))
    Call LOG_write("Argument: ang_nlho = " + ToString(ang_nlho))
    Call LOG_write("Argument: r_mm = " + ToString(r_mm))
    Call LOG_write("Argument: fillCircle = " + ToString(fillCircle))
    Call LOG_write("Argument: crcCol = " + ToString(crcCol))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

         // first calculate rho coordinates
         dist_px = dist_mm*_SNR_PIX_PER_MM

         Call GEN_nlhoAng2rhoAng(ang_nlho)
         ang_rho = GEN_nlhoAng2rhoAng__Result
         theta_rho = DtoR(ang_rho)           // in radians 
         X_rho = CartX(dist_px,theta_rho) + _SNR_POSX_RHO
         Y_rho = CartY(dist_px,theta_rho) + _SNR_POSY_RHO
         
         // transform to lho (RB screen terminal) system
         Call GEN_rho2lhoX(X_rho)
         X = GEN_rho2lhoX__Result
         Call GEN_rho2lhoY(Y_rho)
         Y = GEN_rho2lhoY__Result
         
         r = r_mm*_SNR_PIX_PER_MM
         
         // Draw object on terminal screen
         if fillCircle
            CircleWH X-r,Y-r,2*r,2*r,crcCol,crcCol
         else
            CircleWH X-r,Y-r,2*r,2*r,crcCol
         endif
         
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SNR_putCircle_nlho_mm()")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    

Return
//==============================================================================================
Sub SNR_putCircle2(pvX_mm,pvY_mm,r_mm,fillCircle,crcCol)

    // Updated on 2026-06-22, 22:15
    // 
    // Draws a circle on the radar screen
    //
    // Arguments:
    //  - pvX_mm - mm, x component of position vector from radar/robot to the circle center (rho)
    //  - pvY_mm - mm, y component of position vector from radar/robot to the circle center (rho)
    //  - r_mm - mm, radius of a circle in mm
    //  - fillCircle - 0 for not fill with color, 1 for fill with color
    //  - crcCol - color
    //
    // Return: NONE
    //
    // Calls/depends on these functions/global variables
    // SNR_PIX_PER_MM
    // SNR_POSX_RHO
    // SNR_POSY_RHO
    // "GENERAL_01.BAS": GEN_nlhoAng2rhoAng()
    // "GENERAL_01.BAS": GEN_rho2lhoX
    // "GENERAL_01.BAS": GEN_rho2lhoY
    
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FSTART: SNR_putCircle2")
    Call LOG_write("Argument: pvX_mm = " + ToString(pvX_mm))
    Call LOG_write("Argument: pvY_mm = " + ToString(pvY_mm))
    Call LOG_write("Argument: r_mm = " + ToString(r_mm))
    Call LOG_write("Argument: fillCircle = " + ToString(fillCircle))
    Call LOG_write("Argument: crcCol = " + ToString(crcCol))
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 

         // convert to pixels, make coordinates with respect to origin ,convert to lho
         Call GEN_rho2lhoX(pvX_mm*_SNR_PIX_PER_MM + _SNR_POSX_RHO)
         X = GEN_rho2lhoX__Result
         Call GEN_rho2lhoY(pvY_mm*_SNR_PIX_PER_MM + _SNR_POSY_RHO)
         Y = GEN_rho2lhoY__Result
         
         // radius in pixels
         r = r_mm*_SNR_PIX_PER_MM
         
         // Draw object on terminal screen
         if fillCircle
            CircleWH X-r,Y-r,2*r,2*r,crcCol,crcCol
         else
            CircleWH X-r,Y-r,2*r,2*r,crcCol
         endif
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ 
    Call LOG_write("FEND: SNR_putCircle2")
    // ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~     

Return
//==============================================================================================
Sub SNR_initProgSlider(minVal,maxVal,startVal)

    // initialises progress bar 0-100%
    //
    // Arguments
    // - minVal - minimum value to be mapped into 0-100% progress bar
    // - maxVal - maximum value to be mapped into 0-100% progress bar
    // - startVal - initial value to be mapped into 0-100% progress bar
    //
    // Calls/depends on these functions/global variables
    // SLIDER_NAME - Global variable with slider/progress bar name

    HideSlider _SLIDER_NAME, false
    SetSliderMin _SLIDER_NAME,0          // 0%
    SetSliderMax _SLIDER_NAME,100        // 100%
    

    //Map(ne_FromValue, ne_FromMin, ne_FromMax, ne_ToMin, ne_ToMax)
    progressStart = Map(startVal, minVal,maxVal, 0, 100)  

    SetSliderPos _SLIDER_NAME, progressStart 

Return
//==============================================================================================
Sub SNR_setProgSlider(valToSet,minVal,maxVal)

    // Updates progress bar 0-100%
    // Arguments
    // - valToSet - value to be mapped into 0-100% progress bar
    // - minVal - minimum possible value for valToSet
    // - maxVal - maximum possible value for valToSet
    // 
    // Calls/depends on these functions/global variables
    // SLIDER_NAME - Global variable with slider/progress bar name

    //Map(ne_FromValue, ne_FromMin, ne_FromMax, ne_ToMin, ne_ToMax)
    currProgress = Map(valToSet, minVal,maxVal, 0, 100)  

    SetSliderPos _SLIDER_NAME, currProgress 

Return
//==============================================================================================
Sub SNR_hideProgSlider()

    // hides progress bar
    //
    // Calls/depends on these functions/global variables
    // SLIDER_NAME - Global variable with slider/progress bar name

    HideSlider _SLIDER_NAME, true

Return
