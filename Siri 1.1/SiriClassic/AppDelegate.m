//
//  AppDelegate.m
//  SiriClassic
//
//  Created by Nikita on 7/21/26.
//  Copyright (c) 2026 Nikita. All rights reserved.
//

#import "AppDelegate.h"
#import <AudioToolbox/AudioToolbox.h>

@implementation AppDelegate
bool isListening = true;

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions
{
    // Override point for customization after application launch.
    isListening = false;
    if ([[NSUserDefaults standardUserDefaults] objectForKey:@"swearing"] == nil)
    {
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"swearing"];
    }
    if ([[NSUserDefaults standardUserDefaults] objectForKey:@"websearch"] == nil)
    {
        [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"websearch"];
    }
    [[NSUserDefaults standardUserDefaults] synchronize];
    //AudioServicesPlaySystemSound(1110);
    return YES;
}
							
- (void)applicationWillResignActive:(UIApplication *)application
{
    // Sent when the application is about to move from active to inactive state. This can occur for certain types of temporary interruptions (such as an incoming phone call or SMS message) or when the user quits the application and it begins the transition to the background state.
    // Use this method to pause ongoing tasks, disable timers, and throttle down OpenGL ES frame rates. Games should use this method to pause the game.
}

- (void)applicationDidEnterBackground:(UIApplication *)application
{
    if (isListening)
    {
        AudioServicesPlaySystemSound(1112);
        
        //AudioServicesPlaySystemSound(1112);
    }
    [[NSUserDefaults standardUserDefaults] synchronize];
    // Use this method to release shared resources, save user data, invalidate timers, and store enough application state information to restore your application to its current state in case it is terminated later. 
    // If your application supports background execution, this method is called instead of applicationWillTerminate: when the user quits.
}

- (void)applicationWillEnterForeground:(UIApplication *)application
{
    // Called as part of the transition from the background to the inactive state; here you can undo many of the changes made on entering the background.
}

- (void)applicationDidBecomeActive:(UIApplication *)application
{
    // Restart any tasks that were paused (or not yet started) while the application was inactive. If the application was previously in the background, optionally refresh the user interface.
    if (isListening)
    {
        //AudioServicesPlaySystemSound(1110);
    }
}

- (void)applicationWillTerminate:(UIApplication *)application
{
    // Called when the application is about to terminate. Save data if appropriate. See also applicationDidEnterBackground:.
}

@end
