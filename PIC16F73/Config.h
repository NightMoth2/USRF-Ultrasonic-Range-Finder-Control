/*
 * File:   Config.h
 * Author: NightMoth
 *
 * Created on 8 May 2025, 13:14
 * Finished on 8 May 2025, 13:19
 * 
 * Header file with fuse bits for PIC16F73
 * Copilot comment: This header only defines PIC configuration bits.
 * 
 */
#ifndef CONFIG_H
#define CONFIG_H
    #pragma config FOSC = HS        // Oscillator Selection bits (HS oscillator)
    #pragma config WDTE = OFF       // Watchdog Timer Enable bit (WDT disabled)
    #pragma config PWRTE = ON       // Power-up Timer Enable bit (PWRT enabled)
    #pragma config CP = OFF         // FLASH Program Memory Code Protection bit (Code protection off)
    #pragma config BOREN = ON       // Brown-out Reset Enable bit (BOR enabled)
#endif
