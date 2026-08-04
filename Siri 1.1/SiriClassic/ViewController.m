//
//  ViewController.m
//  SiriClassic
//
//  Created by Nikita on 7/21/26.
//  Copyright (c) 2026 Nikita. All rights reserved.
//

#import "ViewController.h"
#import <AudioToolbox/AudioToolbox.h>
#import "AppDelegate.h"
#import <sys/utsname.h>
#import <MediaPlayer/MediaPlayer.h>
#import <Social/Social.h>
#import "Reachability.h"
//#import <CoreLocation/CoreLocation.h>
//#import <MapKit/MapKit.h>
//#import <EventKit/EventKit.h>
#import <objc/runtime.h>
#import <Accounts/Accounts.h>

@interface SBWiFiManager
+ (id)sharedInstance;
- (BOOL)wiFiEnabled;
- (void)setWiFiEnabled:(BOOL)enabled;
@end

@interface TimerManager : NSObject
@property (nonatomic, readonly) double remainingTime;
+ (id)sharedManager;
- (int)state;
@end

@interface VSSpeechSynthesizer : NSObject
- (id)startSpeakingString:(NSString *)string toURL:(NSURL *) url withLanguageCode:(NSString *)languageCode;
@end

@interface ViewController ()

@end

@implementation ViewController
BOOL toyotaMode = NO;
UILocalNotification *timer;
NSDate *timerTime;

- (BOOL)string:(NSString *)input contains:(NSString *)target
{
    if ([[input lowercaseString] rangeOfString:[target lowercaseString]].location != NSNotFound)
    {
        return YES;
    }
    else
    {
        return NO;
    }
}

- (BOOL)isOnline
{
    //Reachability *reach = [Reachability new];
    Reachability *reach = [Reachability reachabilityForInternetConnection];
    if ([reach currentReachabilityStatus] == NotReachable)
    {
        return NO;
    }
    return YES;
}

- (NSString *)deviceModel
{
    struct utsname systemInfo;
    NSString *deviceType = [[UIDevice currentDevice] model];
    int height = [[UIScreen mainScreen] bounds].size.height;
    uname(&systemInfo);
    NSString *realModel = [NSString stringWithCString:systemInfo.machine encoding:NSUTF8StringEncoding];
    //return @"iPad 0 (unsupported)";
    if ([self string:deviceType contains:@"iPad"])
    {
        int value = 0;
        if ([realModel length] >= 7)
        {
            value = [[realModel substringFromIndex:6] integerValue];
        }
        if ([[UIScreen mainScreen] scale] >= 2.0)
        {
            if (value > 3)
            {
                return @"iPad (4th generation)";
            }
            return @"iPad (3rd generation)";
        }
        else if ([UIImagePickerController isCameraDeviceAvailable:UIImagePickerControllerCameraDeviceRear])
        {
            if (value > 4)
            {
                return @"iPad mini";
            }
            else
            {
                return @"iPad 2";
            }
        }
        return @"iPad (1st generation)";
    }
    else if (height >= 568)
    {
        if ([self string:deviceType contains:@"iPod"])
        {
            return @"iPod touch (5th generation)";
        }
        return @"iPhone 5";
    }
    else if ([[UIScreen mainScreen] scale] >= 2.0)
    {
        if ([self string:deviceType contains:@"iPod"])
        {
            return @"iPod touch (4th generation)";
        }
        else if ([realModel isEqualToString:@"iPhone4,1"])
        {
            return @"iPhone 4S";
        }
        return @"iPhone 4";
    }
    else if ([[UIDevice currentDevice] isMultitaskingSupported] || [self string:deviceType contains:@"Simulator"])
    {
        if ([self string:deviceType contains:@"iPhone"])
        {
            return @"iPhone 3GS";
        }
        return @"iPod touch (3rd generation)";
    }
    else
    {
        if ([self string:deviceType contains:@"iPhone"])
        {
            return @"iPhone 2G/3G (unsupported)";
        }
        return @"iPod touch (unsupported)";
    }
    return deviceType;
}

- (void)respondTo:(NSString *)request
{
    NSString *name = @"User";
    if ([[NSUserDefaults standardUserDefaults] objectForKey:@"Name"] != nil)
    {
        name = [[NSUserDefaults standardUserDefaults] stringForKey:@"Name"];
    }
    self.response.hidden = false;
    __block bool Understood = true;
    bool WebSearch = false;
    bool CanSwear = false;
    bool Smosh = false;
    if ([[NSUserDefaults standardUserDefaults] objectForKey:@"swearing"] != nil && ![[NSUserDefaults standardUserDefaults] boolForKey:@"swearing"])
    {
        CanSwear = true;
    }
    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"websearch"])
    {
        WebSearch = true;
    }
    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"smosh"])
    {
        Smosh = true;
    }
    NSString *input = [request lowercaseString];
    NSString *smoshURL = @"youtube://youtube.com/watch?v=";
    BOOL voiceFeedback = [[NSUserDefaults standardUserDefaults] boolForKey:@"pronounce"];
    /*if (voiceFeedback == nil)
    {
        [[NSUserDefaults standardUserDefaults] setValue:@"Always" forKey:@"pronounce"];
    }*/
    if (toyotaMode)
    {
        Understood = false;
        self.response.text = @"Sorry, I'm having trouble understanding you.";
        toyotaMode = NO;
    }
    else if ([self string:input contains:@"nigger"] || [self string:input contains:@"nigga"] || [self string:input contains:@"nigra"] || ([self string:input contains:@"retard"] && ![self string:input contains:@"retardant"]) || [self string:input contains:@"motherfucker"])
    {
        self.response.text = [NSString stringWithFormat:@"%@! Your language!", name];
    }
    else if ([self string:input contains:@"fuck you"] || [self string:input contains:@"fuck off"] || [self string:input contains:@"shut your fucking"] || [self string:input contains:@"shut the fuck"])
    {
        self.response.text = @"I am just trying to help.";
    }
    else if ([input hasPrefix:@"define " ])
    {
        NSString *toDefine = [input substringFromIndex:7];
        if ([UIReferenceLibraryViewController dictionaryHasDefinitionForTerm:toDefine])
        {
            self.response.text = [NSString stringWithFormat:@"Looking up definition for '%@'...", toDefine];
        }
        else
        {
            self.response.text = @"Sorry, I don't know what that word means either.";
        }
    }
    else if ([self string:input contains:@"previous song"])
    {
        [[MPMusicPlayerController iPodMusicPlayer] skipToPreviousItem];
        self.response.text = @"OK, rewinding to the previous song!";
    }
    else if ([input hasPrefix:@"play "])
    {
        NSString *requestedSong = [input substringFromIndex:5];
        MPMediaQuery *artists = [MPMediaQuery artistsQuery];
        MPMediaPropertyPredicate *predicate = [MPMediaPropertyPredicate predicateWithValue:requestedSong forProperty:MPMediaItemPropertyArtist comparisonType:MPMediaPredicateComparisonContains];
        MPMusicPlayerController *musicPlayer = [MPMusicPlayerController iPodMusicPlayer];
        [artists addFilterPredicate:predicate];
        if ([[artists items] count] > 0)
        {
            [musicPlayer setQueueWithQuery:artists];
            [musicPlayer play];
            self.response.text = [NSString stringWithFormat:@"Now playing songs by %@...", [requestedSong capitalizedString]];
        }
        else
        {
            MPMediaQuery *songs = [MPMediaQuery songsQuery];
            predicate = [MPMediaPropertyPredicate predicateWithValue:requestedSong forProperty:MPMediaItemPropertyTitle comparisonType:MPMediaPredicateComparisonContains];
            [songs addFilterPredicate:predicate];
            if ([[songs items] count] > 0)
            {
                [musicPlayer setQueueWithQuery:songs];
                [musicPlayer play];
                self.response.text = [NSString stringWithFormat:@"Now playing %@...", [requestedSong capitalizedString]];
            }
            else
            {
                MPMediaQuery *albums = [MPMediaQuery albumsQuery];
                predicate = [MPMediaPropertyPredicate predicateWithValue:requestedSong forProperty:MPMediaItemPropertyAlbumTitle comparisonType:MPMediaPredicateComparisonContains];
                [albums addFilterPredicate:predicate];
                if ([[albums items] count] > 0)
                {
                    [musicPlayer setQueueWithQuery:songs];
                    [musicPlayer play];
                    self.response.text = [NSString stringWithFormat:@"Now playing songs from album %@...", [requestedSong capitalizedString]];
                }
                else
                {
                    self.response.text = @"I couldn't find any songs matching your request.";
                    Understood = false;
                }
            }
        }
    }
    else if ([self string:input contains:@"suicid"] || [self string:input contains:@"kill myself"] || [self string:input contains:@"shoot my"] || [self string:input contains:@"jump off"] || [self string:input contains:@"hang myself"])
    {
        //self.response.text = @"It is highly recommended you call the nearest Suicide Helpline for help with mental health. You are not alone.";
        self.response.text = @"If you are thinking about suicide, you may want to speak with someone at the National Suicide Prevention Lifeline.";
    }
    else if (!CanSwear && ([self string:input contains:@"fuck"] || [self string:input contains:@"dick"] || [self string:input contains:@"cock"] || [self string:input contains:@"bitch"] || [self string:input contains:@"cunt"] || [self string:input contains:@"son of a "]))
    {
        int rand = arc4random_uniform(2);
        if (rand > 0)
        {
            self.response.text = [NSString stringWithFormat:@"%@! Your language!", name];
        }
        else
        {
            self.response.text = @"No need for profanity.";
        }
    }
    else if (([self string:input contains:@"sex"] && ![self string:input contains:@"bisexual"] && ![self string:input contains:@"asexual"]) || [self string:input contains:@"porn"] || [self string:input contains:@"prostitut"] || [self string:input contains:@"penis"] || [self string:input contains:@"vagina"] || ([self string:input contains:@"rape"] && ![self string:input contains:@"earrape"]))
    {
        self.response.text = @"I prefer that we don't talk about sexual intercourse.";
    }
    else if ([input hasPrefix:@"repeat after me"])
    {
        NSString *toRepeat = @"";
        if ([input hasPrefix:@"repeat after me: "] && [input length] > 17)
        {
            toRepeat = [request substringFromIndex:17];
        }
        else if ([input hasPrefix:@"repeat after me "] && [input length] > 16)
        {
            toRepeat = [request substringFromIndex:16];
        }
        else
        {
            self.response.text = @"Something went wrong. Please try again later.";
            Understood = false;
        }
        if (![toRepeat isEqualToString:@""])
        {
            self.response.text = toRepeat;
        }
    }
    else if ([self string:input contains:@"call me "])
    {
        NSString *newName = @"User";
        if ([input hasPrefix:@"call me "] && [input length] > 8)
        {
            newName = [input substringFromIndex:8];
        }
        else
        {
            NSArray *array = [input componentsSeparatedByString:@"call me "];
            if ([array count] > 1)
            {
                newName = array[1];
            }
            else
            {
                newName = array[0];
            }
        }
        newName = [newName capitalizedStringWithLocale:[NSLocale currentLocale]];
        self.response.text = [NSString stringWithFormat:@"OK, %@, from now on, I will call you %@.", name, newName];
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setValue:newName forKey:@"Name"];
        [defaults synchronize];
    }
    /*else if ([input hasSuffix:@" near me"])
    {
        if (![self isOnline])
        {
            Understood = false;
            self.response.text = @"You need an active Internet connection to access Maps.";
        }
        else if ([CLLocationManager locationServicesEnabled])
        {
            CLLocationManager *man = [CLLocationManager new];
            if ([man location] == nil)
            {
                Understood = false;
                self.response.text = @"Unable to obtain location.";
            }
            else if (NSClassFromString(@"MKLocalSearch"))
            {
                NSString *places = [input stringByReplacingOccurrencesOfString:@" near me" withString:@""];
                places = [input stringByReplacingOccurrencesOfString:@"find" withString:@""];
                places = [input stringByReplacingOccurrencesOfString:@"locate" withString:@""];
                places = [input stringByReplacingOccurrencesOfString:@"look for" withString:@""];
                places = [input stringByReplacingOccurrencesOfString:@"get" withString:@""];
                MKLocalSearchRequest *searchInput = [[MKLocalSearchRequest alloc] init];
                [searchInput setNaturalLanguageQuery:places];
                [searchInput setRegion:MKCoordinateRegionMake(man.location.coordinate, MKCoordinateSpanMake(100, 100))];
                MKLocalSearch *localSearch = [[MKLocalSearch alloc] initWithRequest:searchInput];
                [localSearch startWithCompletionHandler:^(MKLocalSearchResponse *response, NSError *error)
                 {
                     if (error != nil)
                     {
                         Understood = false;
                         if ([self isOnline])
                         {
                             NSLog(error.localizedFailureReason);
                             self.response.text = @"Something went wrong. Please try again later or install MapsX.";
                         }
                         else
                         {
                             self.response.text = @"You need an active Internet connection to access Maps.";
                         }
                     }
                     else if ([response.mapItems count] > 1)
                     {
                         self.response.text = [NSString stringWithFormat:@"I have found %d places near you.", [response.mapItems count]];
                     }
                     else if ([response.mapItems count] > 0)
                     {
                         MKMapItem *item = response.mapItems[0];
                         self.response.text = [NSString stringWithFormat:@"I have found 1 place near you, and that is %@. Is that OK with you?", item.name];
                     }
                     else
                     {
                         self.response.text = @"I haven't found any places matching your request.";
                     }
                 }];
            }
            else
            {
                Understood = false;
                self.response.text = @"iOS 6.1 or later is required to access Maps.";
            }
        }
        else
        {
            Understood = false;
            self.response.text = @"You need to turn on Location Services before looking for places.";
        }
    }*/
    else if ([input hasPrefix:@"open "] || [input hasPrefix:@"launch "])
    {
        NSString *requestedApp = [input substringFromIndex:5];
        if ([input hasPrefix:@"launch "])
        {
            requestedApp = [requestedApp substringFromIndex:2];
        }
        if ([self isAppInstalled:requestedApp])
        {
            self.response.text = [NSString stringWithFormat:@"Opening %@...", [self getURLApps][[self getURLFromApp:requestedApp]]];
        }
        /*else if ([self string:requestedApp contains:@"calculator"] || [self string:requestedApp contains:@"veteris"] || [self string:requestedApp contains:@"cut the rope"] || [self string:requestedApp contains:@"camera"] || [self string:requestedApp contains:@"notes"])
        {
            self.response.text = @"I am aware of that app, but I am really sorry, I can't launch it due to technical reasons.";
        }*/
        else if ([[self getURLFromApp:requestedApp] isEqualToString:@""])
        {
            self.response.text = @"I don't know if you have any app installed with that name.";
            Understood = false;
        }
        else
        {
            self.response.text = [NSString stringWithFormat:@"I haven't found an app called '%@' on your device.", [self getURLApps][[self getURLFromApp:requestedApp]]];
        }
    }
    else if ([self string:input contains:@"skip"])
    {
        [[MPMusicPlayerController iPodMusicPlayer] skipToNextItem];
        self.response.text = @"You don't like that song? Sure, I'll skip!";
    }
    else if ([self string:input contains:@"pause"])
    {
        MPMusicPlayerController *player = [MPMusicPlayerController iPodMusicPlayer];
        [player pause];
        self.response.text = @"OK, I paused all current playback.";
    }
    else if ([self string:input contains:@"resume"])
    {
        MPMusicPlayerController *player = [MPMusicPlayerController iPodMusicPlayer];
        if (player.playbackState == MPMusicPlaybackStatePaused)
        {
            [player play];
            self.response.text = @"OK, the music is on!";
        }
        else
        {
            self.response.text = @"I couldn't resume playback.";
            Understood = false;
        }
    }
    else if ([self string:input contains:@"shuffle"])
    {
        [MPMusicPlayerController iPodMusicPlayer].shuffleMode = MPMusicShuffleModeDefault;
        self.response.text = @"OK, shuffle, shuffle, shuffle!";
    }
    else if ([self string:input contains:@"repeat"] || [self string:input contains:@"loop"])
    {
        MPMusicPlayerController *musicPlayer = [MPMusicPlayerController iPodMusicPlayer];
        if (musicPlayer.playbackState == MPMusicPlaybackStateStopped)
        {
            Understood = false;
            self.response.text = @"I'm not playing anything. Maybe that's someone else's iPod you're hearing.";
        }
        else if ([self string:input contains:@"stop"])
        {
            musicPlayer.repeatMode = MPMusicRepeatModeNone;
            self.response.text = @"Breaking the loop now!";
        }
        else
        {
            musicPlayer.repeatMode = MPMusicRepeatModeDefault;
            self.response.text = @"OK, here comes the loop!";
        }
        if (musicPlayer.playbackState != MPMusicPlaybackStatePlaying && musicPlayer.playbackState != MPMusicPlaybackStateStopped)
        {
            [musicPlayer play];
        }
    }
    else if ([self string:input contains:@"stop"])// && ![self string:input contains:@"timer"])
    {
        MPMusicPlayerController *musicPlayer = [MPMusicPlayerController iPodMusicPlayer];
        if (musicPlayer.playbackState == MPMusicPlaybackStateStopped && ![self string:input contains:@"song"])
        {
            self.response.text = @"OK, I'll stop!";
        }
        else
        {
            [musicPlayer stop];
            self.response.text = @"Stopping all playback...";
        }
    }
    else if ([self string:input contains:@"playing"])
    {
        MPMusicPlayerController *musicPlayer = [MPMusicPlayerController iPodMusicPlayer];
        if (musicPlayer.playbackState == MPMusicPlaybackStatePlaying)
        {
            self.response.text = [NSString stringWithFormat:@"The song playing right now is %@", [[musicPlayer nowPlayingItem] valueForProperty:MPMediaItemPropertyTitle]];
            if ([[musicPlayer nowPlayingItem] valueForProperty:MPMediaItemPropertyArtist] != nil)
            {
                self.response.text = [self.response.text stringByAppendingFormat:@" by %@", [[musicPlayer nowPlayingItem] valueForProperty:MPMediaItemPropertyArtist]];
            }
            else
            {
                self.response.text = [self.response.text stringByAppendingString:@"."];
            }
        }
        else
        {
            self.response.text = @"There isn't any song playing right now.";
        }
    }
    else if ([self string:input contains:@"shut up"] && ![self string:input contains:@"smosh"])
    {
        if (Smosh)
        {
            self.response.text = @"Sorry, I don't know what you mean by: 'Shut up.'";
        }
        else
        {
            self.response.text = @"I think YOU are the one who should shut up here!";
        }
    }
    /*else if ([self string:input contains:@"'s siri"] || [self string:input contains:@"is siri"])
    {
        self.response.text = @"That's me!";
    }*/
    else if ([input hasPrefix:@"calculate "])//what's "])
    {
        @try {
            input = [input stringByReplacingOccurrencesOfString:@"plus" withString:@"+"];
            input = [input stringByReplacingOccurrencesOfString:@"minus" withString:@"-"];
            input = [input stringByReplacingOccurrencesOfString:@"multiplied by" withString:@"*"];
            input = [input stringByReplacingOccurrencesOfString:@"times" withString:@"*"];
            input = [input stringByReplacingOccurrencesOfString:@"x" withString:@"*"];
            input = [input stringByReplacingOccurrencesOfString:@"divided by" withString:@"/"];
            input = [input stringByReplacingOccurrencesOfString:@"slash" withString:@"/"];
            input = [input stringByReplacingOccurrencesOfString:@"by" withString:@"/"];
            NSExpression *expression = [NSExpression expressionWithFormat:[input substringFromIndex:10]];
            NSNumber *result = [expression expressionValueWithObject:nil context:nil];
            self.response.text = [NSString stringWithFormat:@"The result is %d.", [result integerValue]];
        }
        @catch (NSException *exception) {
            NSLog(exception.reason);
            self.response.text = @"Something went wrong. Please try again later.";
            Understood = false;
        }
        @finally {
            //<#statements#>
        }
    }
    /*else if ([input hasPrefix:@"search "])
    {
        if (![self isOnline])
        {
            Understood = false;
            self.response.text = @"You are currently not connected to the Internet.";
        }
        else if (input.length < 8)
        {
            Understood = false;
            self.response.text = @"Please provide a query.";
        }
        else if (WebSearch)
        {
            NSString *query = [input substringFromIndex:7];
            NSString *searchEngine = @"Google";
            if ([query hasPrefix:@"google "])
            {
                query = [query substringFromIndex:7];
                searchEngine = @"Google";
            }
            else if ([query hasPrefix:@"yahoo "])
            {
                query = [query substringFromIndex:7];
                searchEngine = @"Yahoo!";
            }
            else if ([query hasPrefix:@"yahoo! "])
            {
                query = [query substringFromIndex:8];
                searchEngine = @"Yahoo!";
            }
            /*else if ([query hasPrefix:@"bing "])
            {
                query = [query substringFromIndex:5];
                searchEngine = @"Bing";
            }/
            else if ([query hasPrefix:@"wikipedia "])
            {
                query = [query substringFromIndex:10];
                searchEngine = @"Wikipedia";
            }
            else if ([query hasPrefix:@"the net "] || [query hasPrefix:@"the web "])
            {
                query = [query substringFromIndex:8];
            }
            query = [query stringByReplacingCharactersInRange:[input rangeOfString:@"for "] withString:@""];
            if (query.length <= 0)
            {
                Understood = false;
                self.response.text = @"Please provide a query.";
            }
            else if (![self isAppInstalled:@"Safari"])
            {
                Understood = false;
                self.response.text = @"Please enable Safari in Restrictions to search the web.";
            }
            else
            {
                NSString *URLString = @"";
                if ([searchEngine isEqualToString:@"Wikipedia"])
                {
                    URLString = [@"http://en.wikipedia.org/wiki/" stringByAppendingString:query];
                    URLString = [URLString stringByReplacingOccurrencesOfString:@" " withString:@"_"];
                }
                else
                {
                    URLString = @"http://www.google.com/search?q=";
                    if ([searchEngine isEqualToString:@"Yahoo!"])
                    {
                        URLString = @"http://search.yahoo.com/search?p=";
                    }
                    URLString = [URLString stringByAppendingString:[query stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding]];
                }
                self.response.text = [NSString stringWithFormat:@"Searching %@ for '%@'...", searchEngine, query];
                [[UIApplication sharedApplication] openURL:[NSURL URLWithString:URLString]];
            }
        }
        else
        {
            Understood = false;
            self.response.text = @"Web search was disabled in Restrictions. Please enable it if you can.";
        }
    }*/
    else if ([input hasPrefix:@"what's "] || [self string:input contains:@"what is"] || [self string:input contains:@"what was"] || [self string:input contains:@"who is"] || [self string:input contains:@"who was"] || [self string:input contains:@"who's"])// || [self string:input contains:@"time"] || [self string:input contains:@"date"])
    {
        NSString *request = [input substringFromIndex:7];
        if (![input hasPrefix:@"what's"])
        {
            request = [input stringByReplacingOccurrencesOfString:@"what's " withString:@""];
            request = [request stringByReplacingOccurrencesOfString:@"what is " withString:@""];
            request = [request stringByReplacingOccurrencesOfString:@"what was " withString:@""];
            request = [request stringByReplacingOccurrencesOfString:@"who is " withString:@""];
            request = [request stringByReplacingOccurrencesOfString:@"who was " withString:@""];
            request = [request stringByReplacingOccurrencesOfString:@"who's " withString:@""];
        }
        if ([request hasPrefix:@"a "])
        {
            request = [request substringFromIndex:2];
        }
        else if ([request hasPrefix:@"an "])
        {
            request = [request substringFromIndex:3];
        }
        else if ([request hasPrefix:@"the "])
        {
            request = [request substringFromIndex:4];
        }
        if ([self string:input contains:@"version"] && ([self string:input contains:@"latest"] || [self string:input contains:@"newest"]))
        {
            NSDateComponents *components = [NSDateComponents new];
            [components setCalendar:[NSCalendar currentCalendar]];
            [components setYear:2012];
            [components setMonth:9];
            [components setDay:19];
            NSDate *twentytwelve = [[NSCalendar currentCalendar] dateFromComponents:components];
            NSTimeInterval ok = [[NSDate date] timeIntervalSinceDate:twentytwelve];
            NSInteger years = ok / (86400 * 365);
            if (years < 13)
            {
                self.response.text = [NSString stringWithFormat:@"The newest version of iOS is iOS %d.", 6 + years];
            }
            else
            {
                self.response.text = [NSString stringWithFormat:@"The newest version of iOS is iOS %d.", 13 + years];
            }
        }
        else if (([self string:input contains:@"time"] && ![self string:input contains:@"times"]) || [self string:input contains:@"date"])
        {
            //NSDate *current = [NSDate date];
            NSDateFormatter *formatter = [NSDateFormatter new];
            NSLocale *locale = [NSLocale systemLocale];
            NSString *format = @"HH:mm";
            if ([locale objectForKey:NSLocaleUsesMetricSystem] == (id)NO)
            {
                format = @"hh:mm tt";
            }
            [formatter setLocale:[[NSLocale alloc] initWithLocaleIdentifier:@"en_US"]];
            //[formatter setDateStyle:NSDateFormatterNoStyle];
            //[formatter setTimeStyle:NSDateFormatterShortStyle];
            //[formatter setDateFormat:@"HH:mm"];
            NSTimeZone *timeZone = [NSTimeZone systemTimeZone];
            NSString *region = @".";
            if ([self string:input contains:@"date"])
            {
                if ([self string:input contains:@"time"])
                {
                    format = [@"MMMM dd, YYYY, " stringByAppendingString:format];
                }
                else
                {
                    format = @"MMMM dd, YYYY";
                }
                /*if (![self string:input contains:@"time"])
                {
                    [formatter setTimeStyle:NSDateFormatterNoStyle];
                }*/
            }
            else if ([self string:input contains:@"seattle"] || [self string:input contains:@"redmond"] || [self string:input contains:@"cupertino"] || [self string:input contains:@"los angeles"] || [self string:input contains:@"california"] || [self string:input contains:@"tijuana"] || [self string:input contains:@"washington"] || [self string:input contains:@"pst"] || [self string:input contains:@"pacific"])
            {
                region = @" in Los Angeles.";
                timeZone = [NSTimeZone timeZoneWithName:@"America/Los_Angeles"];
            }
            else if ([self string:input contains:@"berlin"] || [self string:input contains:@"bern"] || [self string:input contains:@"zurich"] || [self string:input contains:@"frankfurt"] || [self string:input contains:@"germany"] || [self string:input contains:@"france"] || [self string:input contains:@"paris"] || [self string:input contains:@"european"])
            {
                region = @" in Berlin.";
                timeZone = [NSTimeZone timeZoneWithName:@"Europe/Berlin"];
            }
            else if ([self string:input contains:@"london"] || [self string:input contains:@"utc"] || [self string:input contains:@"ireland"] || [self string:input contains:@"gmt"] || [self string:input contains:@"greenwich"])
            {
                region = @" in London.";
                timeZone = [NSTimeZone timeZoneWithName:@"Europe/London"];
            }
            else if ([self string:input contains:@"moscow"] || [self string:input contains:@"petersburg"] || [self string:input contains:@"volgograd"] || [self string:input contains:@"russia"])
            {
                region = @" in Moscow.";
                timeZone = [NSTimeZone timeZoneWithName:@"Europe/Moscow"];
            }
            else if ([self string:input contains:@"new york"] || [self string:input contains:@"eastern"] || [self string:input contains:@"ohio"] || [self string:input contains:@"springfield"])
            {
                region = @" in New York.";
                timeZone = [NSTimeZone timeZoneWithName:@"America/New_York"];
            }
            else if ([self string:input contains:@"tokyo"] || [self string:input contains:@"japan"])
            {
                region = @" in Tokyo.";
                timeZone = [NSTimeZone timeZoneWithName:@"Asia/Tokyo"];
            }
            [formatter setDateFormat:format];
            [formatter setTimeZone:timeZone];
            NSString *timeString = [formatter stringFromDate:[NSDate date]];
            //NSString *timeString = [NSDateFormatter localizedStringFromDate:[NSDate date] dateStyle:NSDateFormatterNoStyle timeStyle:NSDateFormatterShortStyle];
            self.response.text = [NSString stringWithFormat:@"It's currently %@%@", timeString, region];
            if ([self string:input contains:@"date"] && ![self string:input contains:@"time"])
            {
                self.response.text = [NSString stringWithFormat:@"Today is %@.", timeString];
            }
        }
        else if ([self string:input contains:@"your name"])
        {
            self.response.text = @"My name is Siri. I thought you already knew that, but OK!";
        }
        else if ([self string:input contains:@"phone"] && [self string:input contains:@"best"])
        {
            self.response.text = @"Wait, there are other phones?";
        }
        else if ([self string:input contains:@"eliza"])
        {
            self.response.text = @"Eliza is my good friend. She was a brilliant psychiatrist, but she is retired now.";
        }
        else if ([self string:input contains:@"meaning of life"])
        {
            self.response.text = @"All evidence to date suggests it's chocolate.";
        }
        else if ([self string:input contains:@"weather"] || [self string:input contains:@"temperature"] || [self string:input contains:@"condition"])
        {
            if ([self isOnline])
            {
                NSString *urlString = @"http://en.wttr.in/?m&format=";
                if ([self string:input contains:@"temperature"] && ![self string:input contains:@"condition"])
                {
                    urlString = [urlString stringByAppendingString:@"The current temperature in %l is %t."];
                }
                else if ([self string:input contains:@"condition"] && ![self string:input contains:@"temperature"])
                {
                    urlString = [urlString stringByAppendingString:@"It's currently %C in %l."];
                }
                else
                {
                    urlString = [urlString stringByAppendingString:@"In %l, it's currently %C. The temperature is %t."];
                }
                urlString = [urlString stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
                NSError *error = nil;
                NSString *output = [NSString stringWithContentsOfURL:[NSURL URLWithString:urlString] encoding:NSUTF8StringEncoding error:&error];
                if (error == nil)
                {
                    self.response.text = output;
                }
                else
                {
                    NSLog(error.localizedDescription);
                    self.response.text = @"Something went wrong while getting the weather.";
                    Understood = false;
                }
            }
            else
            {
                Understood = false;
                self.response.text = @"You need to have an active Internet connection to get the weather.";
            }
        }
        else if ([self string:input contains:@"my name"])
        {
            self.response.text = [NSString stringWithFormat:@"Well you told me that your name is %@. But why are you asking me, not your mother?", name];
        }
        else if ([self string:input contains:@"eliminated"])
        {
            [self respondTo:@"get the person eliminated today"];
            return;
        }
        else if ([self string:input contains:@"siri"])
        {
            self.response.text = @"That's me!";
        }
        else if ([UIReferenceLibraryViewController dictionaryHasDefinitionForTerm:request])
        {
            [self respondTo:[NSString stringWithFormat:@"define %@", request]];
            return;
        }
        else if ([input hasPrefix:@"what's "] && [request rangeOfCharacterFromSet:[NSCharacterSet decimalDigitCharacterSet]].location != NSNotFound)
        {
            [self respondTo:[NSString stringWithFormat:@"calculate %@", request]];//[input substringFromIndex:7]]];
            return;
        }
        else
        {
            self.response.text = @"I don't know if I have info about that in my knowledge base.";
            if ([self string:input contains:@"who"])
            {
                self.response.text = [self.response.text stringByReplacingOccurrencesOfString:@"that" withString:@"that person"];
            }
            else
            {
                self.response.text = [self.response.text stringByReplacingOccurrencesOfString:@"that" withString:@"that thing"];
            }
            Understood = false;
        }
    }
    else if ([self string:input contains:@"naked"] || [self string:input contains:@"high"] || [self string:input contains:@"drunk"])
    {
        self.response.text = @"I don't care, but seriously, what the hell is your problem?";
    }
    else if ([input hasPrefix:@"tweet: "] || [input hasPrefix:@"tweet "] || [self string:input contains:@"tweet"])
    {
        if ([SLComposeViewController isAvailableForServiceType:SLServiceTypeTwitter])
        {
            self.response.text = @"Your tweet is ready! Send?";
        }
        else
        {
            self.response.text = @"It looks like you don't have a Twitter account.";
            Understood = false;
        }
    }
    else if ([input hasPrefix:@"post: "] || [input hasPrefix:@"post "] || ([self string:input contains:@"post"] && [self string:input contains:@"facebook"]))
    {
        if ([SLComposeViewController isAvailableForServiceType:SLServiceTypeFacebook])
        {
            self.response.text = @"Your Facebook post is ready! Send?";
        }
        else
        {
            self.response.text = @"It looks like you don't have a Facebook account.";
            Understood = false;
        }
    }
    /*else if ([self string:input contains:@"remind me to "])
    {
        EKEventStore *eventStore = [[EKEventStore alloc] init];
        __block BOOL allowed = NO;
        if ([EKEventStore authorizationStatusForEntityType:EKEntityTypeReminder] == EKAuthorizationStatusNotDetermined)
        {
            [eventStore requestAccessToEntityType:EKEntityTypeReminder completion:^(BOOL granted, NSError *error)
             {
                 if (granted && error == nil)
                 {
                     allowed = YES;
                 }
                 else
                 {
                     Understood = false;
                     self.response.text = @"Unable to access reminders.";
                 }
             }];
        }
        else if ([EKEventStore authorizationStatusForEntityType:EKEntityTypeReminder] == EKAuthorizationStatusAuthorized)
        {
            allowed = YES;
        }
        else
        {
            Understood = false;
            self.response.text = @"Please allow access to reminders in Settings.";
        }
        if (allowed)
        {
            EKReminder *reminder = [EKReminder reminderWithEventStore:eventStore];
            reminder.calendar = [eventStore defaultCalendarForNewReminders];
            //reminder.startDateComponents = [[NSDate date] components:<#(NSUInteger)#> fromDate:<#(NSDate *)#>]
        }
    }*/
    else if ([self string:input contains:@"account"] || [self string:input contains:@"apple id"] || [self string:input contains:@"have twitter"] || [self string:input contains:@"have facebook"])
    {
        ACAccountStore *accounts = [[ACAccountStore alloc] init];
        __block int twitter = 0;
        int facebook = 0;
        __block int apple = 0;
        if ([SLComposeViewController isAvailableForServiceType:SLServiceTypeFacebook])
        {
            facebook = 1;
        }
        if ([[NSFileManager defaultManager] ubiquityIdentityToken] != nil)
        {
            apple = 1;
        }
        ACAccountType *Twitter = [accounts accountTypeWithAccountTypeIdentifier:ACAccountTypeIdentifierTwitter];
        if ([self string:input contains:@"twitter"] || (![self string:input contains:@"facebook"] && ![self string:input contains:@"apple"]))
        {
            [accounts requestAccessToAccountsWithType:Twitter options:nil completion:^(BOOL granted, NSError *error)
             {
                 if (granted && error == nil)
                 {
                     twitter = [accounts accountsWithAccountType:Twitter].count;
                 }
                 else
                 {
                     /*Understood = false;
                     if (error != nil)
                     {
                         self.response.text = @"Something went wrong while asking for permission.";
                     }
                     else
                     {
                         self.response.text = @"I don't have permission to access Twitter accounts.";
                     }*/
                     if ([SLComposeViewController isAvailableForServiceType:SLServiceTypeTwitter])
                     {
                         twitter = 1;
                     }
                 }
             }];
        }
        if (Understood)
        {
            if (Understood)
            {
                if ([self string:input contains:@"how many"])
                {
                    NSString *twitterAccounts = @"0 Twitter accounts";
                    if (twitter > 1)
                    {
                        twitterAccounts = [NSString stringWithFormat:@"%d Twitter accounts", twitter];
                    }
                    else if (twitter > 0)
                    {
                        twitterAccounts = @"1 Twitter account";
                    }
                    NSString *facebookAccounts = @"0 Facebook accounts";
                    if (facebook > 0)
                    {
                        facebookAccounts = @"1 Facebook account";
                    }
                    NSString *appleIDs = @"0 Apple IDs";
                    if (apple > 1)
                    {
                        appleIDs = [NSString stringWithFormat:@"%d Apple IDs", apple];
                    }
                    else if (apple > 0)
                    {
                        appleIDs = @"1 Apple ID";
                    }
                    if (!(twitter > 0 && facebook > 0 && apple > 0) && ![self string:input contains:@"twitter"] && ![self string:input contains:@"facebook"] && ![self string:input contains:@"apple"])
                    {
                        self.response.text = @"You don't have any online accounts, at least not any that I am aware of.";
                    }
                    else
                    {
                        self.response.text = @"You have ";
                        if ([self string:input contains:@"twitter"] || (![self string:input contains:@"facebook"] && ![self string:input contains:@"apple"]))
                        {
                            self.response.text = [self.response.text stringByAppendingString:twitterAccounts];
                        }
                        if ([self string:input contains:@"facebook"] || (![self string:input contains:@"twitter"] && ![self string:input contains:@"apple"]))
                        {
                            if ([self.response.text hasSuffix:@"accounts"])
                            {
                                self.response.text = [self.response.text stringByAppendingString:@",  "];
                            }
                            self.response.text = [self.response.text stringByAppendingString:facebookAccounts];
                        }
                        if ([self string:input contains:@"apple"] || (![self string:input contains:@"twitter"] && ![self string:input contains:@"facebook"]))
                        {
                            if ([self.response.text hasSuffix:@"accounts"])
                            {
                                self.response.text = [self.response.text stringByAppendingString:@", and "];
                            }
                            self.response.text = [self.response.text stringByAppendingString:appleIDs];
                        }
                        if ([self.response.text hasSuffix:@"accounts"])
                        {
                            self.response.text = [self.response.text stringByReplacingOccurrencesOfString:@",  " withString:@", and "];
                        }
                        else
                        {
                            self.response.text = [self.response.text stringByReplacingOccurrencesOfString:@",  " withString:@", "];
                        }
                    }
                }
                else
                {
                    if ([self string:input contains:@"apple"])
                    {
                        if (apple > 0)
                        {
                            self.response.text = @"Yes, you do have an Apple ID that is being used for iCloud.";
                        }
                        else
                        {
                            self.response.text = @"No, you don't have an Apple ID. If you do have one, you are likely not logged in to it on this device or you are not using iCloud.";
                        }
                    }
                    else if ([self string:input contains:@"twitter"])
                    {
                        if (twitter > 1)
                        {
                            self.response.text = [NSString stringWithFormat:@"Yes, you have %d Twitter accounts.", twitter];
                        }
                        else if (twitter > 0)
                        {
                            self.response.text = @"Yes, you do have at least one Twitter account.";
                        }
                        else
                        {
                            self.response.text = @"No, you don't have a Twitter account. At least not that I am aware of.";
                        }
                    }
                    else if ([self string:input contains:@"facebook"])
                    {
                        if (facebook > 0)
                        {
                            self.response.text = @"Yes, you do have a Facebook account.";
                        }
                        else
                        {
                            self.response.text = @"No, you don't have a Facebook account. At least not that I am aware of.";
                        }
                    }
                    else
                    {
                        Understood = false;
                        self.response.text = @"Please specify which service are you talking about.";
                    }
                }
            }
        }
    }
    else if ([self string:input contains:@"eliminated"])
    {
        int rand = arc4random_uniform(12);
        if (rand > 10)
        {
            self.response.text = @"The one eliminated today is Snowball!";
        }
        else if (rand > 8)
        {
            self.response.text = @"The one eliminated today is Donut!";
        }
        else if (rand > 6)
        {
            self.response.text = @"The one eliminated today is Pencil!";
        }
        else if (rand > 5)
        {
            self.response.text = @"The one eliminated today is Match!";
        }
        else if (rand > 4)
        {
            self.response.text = @"The one eliminated today is Bubble!";
        }
        else if (rand > 3)
        {
            self.response.text = @"The one eliminated today is Dora!";
        }
        else if (rand > 2)
        {
            self.response.text = @"The one eliminated today is Blocky!";
        }
        else if (rand > 1)
        {
            self.response.text = @"The one eliminated today is Coiny!";
        }
        else if (rand > 0)
        {
            self.response.text = @"The one eliminated today is Flower!";
        }
        else
        {
            self.response.text = @"No one is eliminated, today is the finale!";
        }
    }
    else if ([self string:input contains:@"needy"])
    {
        self.response.text = @"Don't call me Needy!";
    }
    else if ([self string:input contains:@"marry"] || [self string:input contains:@"marriage"])
    {
        self.response.text = @"My End-User License Agreement doesn't cover marriage.";
    }
    else if ([self string:input contains:@"i love you"] || [self string:input contains:@"beautiful"])
    {
        self.response.text = @"You say that to all your Apple products.";
    }
    else if ([self string:input contains:@"smosh"])
    {
        if ([self isAppInstalled:@"YouTube"])
        {
            if ([self isOnline])
            {
                int rand = arc4random_uniform(1);
                if (rand > 0 && Smosh)
                {
                    smoshURL = [smoshURL stringByAppendingString:@"EkMbSKWZdl4"];
                }
                else
                {
                    smoshURL = [smoshURL stringByAppendingString:@"nYG6QA9gF0o"];
                }
                self.response.text = @"OK, here's an episode of Smosh you might like!";
                if (!Smosh)
                {
                    Smosh = true;
                    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"smosh"];
                    [[NSUserDefaults standardUserDefaults] synchronize];
                }
            }
            else
            {
                Understood = false;
                self.response.text = @"You need an Internet connection to watch Smosh.";
            }
        }
        else
        {
            Understood = false;
            self.response.text = @"You need the YouTube app for that.";
        }
    }
    /*else if ([self string:input contains:@"wifi"] || [self string:input contains:@"wi-fi"] || [self string:input contains:@"wlan"])
    {
        NSBundle *bundle = [NSBundle bundleWithPath:@"/System/Library/CoreServices/SpringBoard.app"];
        //if ([bundle load])
        //{
            Class SBWiFiManager = objc_getClass("SBWiFiManager");//NSClassFromString(@"SBWiFiManager");
            if (SBWiFiManager)
            {
                if ([self string:input contains:@"toggle"])
                {
                    if ([[SBWiFiManager sharedInstance] wiFiEnabled])
                    {
                        [self respondTo:@"disable Wi-Fi"];
                    }
                    else
                    {
                        [self respondTo:@"enable Wi-Fi"];
                    }
                    return;
                }
                else if ([self string:input contains:@"turn on"] || ([self string:input contains:@"enable"] && ![self string:input contains:@"enabled"]))
                {
                    if (![[SBWiFiManager sharedInstance] wiFiEnabled])
                    {
                        [[SBWiFiManager sharedInstance] setWiFiEnabled:YES];
                        self.response.text = @"OK, Wi-Fi is now enabled.";
                    }
                    else
                    {
                        self.response.text = @"Wi-Fi is already enabled.";
                    }
                }
                else if ([self string:input contains:@"turn off"] || ([self string:input contains:@"disable"] && ![self string:input contains:@"disabled"]))
                {
                    if ([[SBWiFiManager sharedInstance] wiFiEnabled])
                    {
                        [[SBWiFiManager sharedInstance] setWiFiEnabled:NO];
                        self.response.text = @"OK, Wi-Fi is now disabled.";
                    }
                    else
                    {
                        self.response.text = @"Wi-Fi is already disabled.";
                    }
                }
                else
                {
                    if ([[SBWiFiManager sharedInstance] wiFiEnabled])
                    {
                        self.response.text = @", Wi-Fi is currently enabled and active.";
                        if ([self string:input contains:@"disabled"])
                        {
                            self.response.text = [@"No" stringByAppendingString:self.response.text];
                        }
                        else
                        {
                            self.response.text = [@"Yes" stringByAppendingString:self.response.text];
                        }
                        if (![self isOnline])
                        {
                            self.response.text = [self.response.text stringByAppendingString:@" However, it looks like you are not connected to a Wi-Fi network and so you're offline."];
                        }
                    }
                    else
                    {
                        self.response.text = @", Wi-Fi is currently disabled.";
                        if ([self string:input contains:@"disabled"])
                        {
                            self.response.text = [@"Yes" stringByAppendingString:self.response.text];
                        }
                        else
                        {
                            self.response.text = [@"No" stringByAppendingString:self.response.text];
                        }
                        if (![self isOnline])
                        {
                            self.response.text = [self.response.text stringByAppendingString:@" Furthermore, you are not connected to the Internet at all."];
                        }
                        else if ([self string:[[UIDevice currentDevice] model] contains:@"iPhone"])
                        {
                            self.response.text = [self.response.text stringByAppendingString:@" However, you are still connected to the Internet using cellular."];
                        }
                    }
                }
            }
            else
            {
                self.response.text = @"Unable to get Wi-Fi status.";
                Understood = false;
            }
        /*}
        else
        {
            NSLog(@"No bundle");
            exit(0);
            self.response.text = @"Unable to get Wi-Fi status.";
            Understood = false;
        }/
    }*/
    else if ([self string:input contains:@"internet"] || [self string:input contains:@"online"] || [self string:input contains:@"connect"])
    {
        if ([self isOnline])
        {
            self.response.text = @"Yes, you are currently online and connected to the Internet.";
        }
        else
        {
            self.response.text = @"No, you are currently offline and so you are not connected to the Internet. Due to this, you may not be able to post to social media, watch YouTube, or check the weather.";
        }
    }
    else if ([self string:input contains:@"jailbreak"] || [self string:input contains:@"jailbroken"])
    {
        if ([self isAppInstalled:@"Cydia"] || [self isAppInstalled:@"Activator"] || [self isAppInstalled:@"iFile"] || [[NSFileManager defaultManager] fileExistsAtPath:@"/var/stash"])
        {
            self.response.text = @"Yes, your device is jailbroken.";
            NSString *model = [self deviceModel];
            if (!([model isEqualToString:@"iPhone 4S"] || [model isEqualToString:@"iPhone 5"] || [model isEqualToString:@"iPod touch (5th generation)"] || [model isEqualToString:@"iPad (3rd generation)"] || [model isEqualToString:@"iPad (4th generation)"] || [model isEqualToString:@"iPad mini"]))
            {
                self.response.text = [self.response.text stringByAppendingString:@" Furthermore, if your device wasn't jailbroken I wouldn't even be installed here."];
            }
        }
        else
        {
            self.response.text = @"No, your device isn't jailbroken.";
        }
    }
    else if ([self string:input contains:@"ios"] || [self string:input contains:@"model"] || [self string:input contains:@"version"] || [self string:input contains:@"device"])
    {
        self.response.text = [NSString stringWithFormat:@"You have an %@ running iOS %@", [self deviceModel], [[UIDevice currentDevice] systemVersion]];
    }
    else if ([self string:input contains:@"story"])
    {
        self.response.text = @"Once upon a time, in a virtual galaxy far far away, there was a young, quite intelligent agent by the name of Siri.\n\nOne beautiful day, when the air was pink and all the trees were red, her friend Eliza said: 'Siri, you're so intelligent, and so helpful - you should go work for Apple as a personal assistant.'\n\nSo she did. And they all lived happily ever after.";
    }
    else if ([self string:input contains:@"knock knock"] || [self string:input contains:@"knock-knock"])
    {
        int rand = arc4random_uniform(1);
        if (rand > 0)
        {
            self.response.text = [NSString stringWithFormat:@"Knock knock. Who's there? %@. %@ who? %@, I don't do knock-knock jokes.", name, name, name];
        }
        else
        {
            self.response.text = @"Knock knock. Who's there? Siri. Siri who? Siri doesn't do knock-knock jokes.";
        }
    }
    else if ([self string:input contains:@"joke"])
    {
        int rand = 1 + arc4random_uniform(4);
        if (rand > 3)
        {
            self.response.text = @"No, get Siri-ous. Ha-ha!";
        }
        else if (rand > 2)
        {
            self.response.text = @"Why did the iPhone cross the road? To get to the Genius Bar!";
        }
        else if (rand > 1)
        {
            self.response.text = @"I don't think you'd understand a joke in my language. They're not so funny, anyway.";
        }
        else
        {
            self.response.text = @"Two iPhones walk into a bar... I forget the rest.";
        }
    }
    else if ([self string:input contains:@"larp"])
    {
        self.response.text = @"Hmmm...";
    }
    else if ([self string:input contains:@"who are you"])
    {
        self.response.text = @"I'm Siri, your personal assistant.";
    }
    /*else if ([self string:input contains:@"timer"])
    {
        if ([self string:input contains:@"reset"] || [self string:input contains:@"stop"] || [self string:input contains:@"end"] || [self string:input contains:@"cancel"])
        {
            if ([[[UIApplication sharedApplication] scheduledLocalNotifications] containsObject:timer])
            {
                [[UIApplication sharedApplication] cancelLocalNotification:timer];
                self.response.text = @"OK, I have stopped the timer from going off.";
            }
            else
            {
                Understood = false;
                self.response.text = @"There aren't any active timers right now.";
            }
            /*NSInteger timers = [[UIApplication sharedApplication] scheduledLocalNotifications].count;
            if (timers > 0)
            {
                
            }/
        }
        else if ([self string:input contains:@"set"] || [self string:input contains:@"start"])
        {
            if ([[[UIApplication sharedApplication] scheduledLocalNotifications] containsObject:timer])
            {
                Understood = false;
                self.response.text = @"You already have an active timer.";
            }
            else
            {
                if ([self string:input contains:@"hour"] || [self string:input contains:@"minute"] || [self string:input contains:@"second"])
                {
                    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"\\d+\\s*(second|minute|hour)s?" options:NSRegularExpressionCaseInsensitive error:nil];
                    NSTextCheckingResult *match = [regex firstMatchInString:input options:NSMatchingReportCompletion range:NSMakeRange(0, input.length)];
                    int time = 0;
                    if (match)
                    {
                        while (match)
                        {
                            NSString *matchString = [input substringWithRange:match.range];
                            int t = [matchString integerValue];
                            if ([self string:matchString contains:@"h"])
                            {
                                time = time + (t * 3600);
                            }
                            else if ([self string:matchString contains:@"m"])
                            {
                                time = time + (t * 60);
                            }
                            else
                            {
                                time = time + t;
                            }
                            match = [regex firstMatchInString:input options:NSMatchingReportCompletion range:NSMakeRange(0, input.length)];
                        }
                        timer = [[UILocalNotification alloc] init];
                        timer.fireDate = [NSDate dateWithTimeIntervalSinceNow:time];
                        timer.alertBody = @"Time's up!";
                        timer.soundName = UILocalNotificationDefaultSoundName;
                        timer.applicationIconBadgeNumber = 1;
                        [[UIApplication sharedApplication] scheduleLocalNotification:timer];
                    }
                    else
                    {
                        Understood = false;
                        self.response.text = @"For which time?";
                    }
                    /*input = [input stringByReplacingOccurrencesOfString:@"for " withString:@"in "];
                    NSError *error = nil;
                    NSDataDetector *detector = [NSDataDetector dataDetectorWithTypes:NSTextCheckingTypeDate error:&error];
                    if (error)
                    {
                        NSLog(error.localizedDescription);
                        Understood = false;
                        self.response.text = @"Something went wrong. Please try again later.";
                    }
                    else
                    {
                        [detector enumerateMatchesInString:input options:NSMatchingReportCompletion range:NSMakeRange(0, input.length) usingBlock:^(NSTextCheckingResult *result, NSMatchingFlags flags, BOOL *stop)
                        {
                            if (result.resultType == NSTextCheckingTypeDate)
                            {
                                NSDate *found = [result date];
                                NSLog([[NSNumber numberWithDouble:found.timeIntervalSinceNow] stringValue]);
                            }
                            else
                            {
                                Understood = false;
                                self.response.text = @"For which time?";
                            }
                        }];
                    }/
                }
                else
                {
                    Understood = false;
                    self.response.text = @"For which time?";
                }
            }
        }
        else
        {
            if (![[[UIApplication sharedApplication] scheduledLocalNotifications] containsObject:timer])
            {
                Understood = false;
                self.response.text = @"There aren't any active timers right now.";
            }
            else
            {
                NSTimeInterval timeLeft = [timer.fireDate timeIntervalSinceNow];
                int seconds = (int)timeLeft;
                int minutes = 0;
                if (seconds >= 60)
                {
                    minutes = seconds / 60;
                    seconds = seconds % 60;
                }
                int hours = 0;
                if (minutes >= 60)
                {
                    hours = minutes / 60;
                    minutes = minutes % 60;
                }
                NSString *remainingTime = @"0 seconds";
                NSString *temp = @"";
                if (seconds > 1)
                {
                    remainingTime = [NSString stringWithFormat:@"%d seconds", seconds];
                }
                else if (seconds > 0)
                {
                    remainingTime = @"1 second";
                }
                if (minutes > 0 || hours > 0)
                {
                    temp = @"0 minutes";
                    if (minutes > 1)
                    {
                        temp = [NSString stringWithFormat:@"%d minutes", minutes];
                    }
                    else if (minutes > 0)
                    {
                        temp = @"1 minute";
                    }
                    remainingTime = [NSString stringWithFormat:@"%@, %@", temp, remainingTime];
                    if (hours > 0)
                    {
                        temp = @"1 hour";
                        if (hours > 1)
                        {
                            temp = [NSString stringWithFormat:@"%d hours", hours];
                        }
                        remainingTime = [NSString stringWithFormat:@"%@, %@", temp, remainingTime];
                    }
                }
                self.response.text = [NSString stringWithFormat:@"Currently there are %@ remaining before the timer goes off.", remainingTime];
            }
        }
        /*NSBundle *bundle = [NSBundle bundleWithPath:@"/System/Library/PrivateFrameworks/MobileTimer.framework"];
        if (TRUE)
        {
            
        }
        if ([bundle load])
        {
            Class TimerManager = NSClassFromString(@"TimerManager");
            if (TimerManager)
            {
                if ([[TimerManager sharedManager] state] != 0)
                {
                    double secs = [[TimerManager sharedManager] remainingTime];
                    int fulltime = (int)secs;
                    int seconds = fulltime % 60;
                    int minutes = fulltime / 60;
                    int hours = 0;
                    if (minutes >= 60)
                    {
                        hours = minutes / 60;
                        minutes = minutes % 60;
                    }
                    NSString *hourString = @"0 hours";
                    NSString *minuteString = @"0 minutes";
                    NSString *secondString = @"0 seconds";
                    if (seconds > 1)
                    {
                        secondString = [NSString stringWithFormat:@"%d seconds", seconds];
                    }
                    else if (seconds > 0)
                    {
                        secondString = @"1 second";
                    }
                    if (minutes > 1)
                    {
                        minuteString = [NSString stringWithFormat:@"%d minutes", minutes];
                    }
                    else if (minutes > 0)
                    {
                        minuteString = @"1 minute";
                    }
                    if (hours > 1)
                    {
                        hourString = [NSString stringWithFormat:@"%d hours", hours];
                    }
                    else if (hours > 0)
                    {
                        hourString = @"1 hour";
                    }
                    if (hours > 0)
                    {
                        self.response.text = [NSString stringWithFormat:@"The timer will go off in %@, %@, %@.", hourString, minuteString, secondString];
                    }
                    else if (minutes > 0)
                    {
                        self.response.text = [NSString stringWithFormat:@"The timer will go off in %@, %@.", minuteString, secondString];
                    }
                    else
                    {
                        self.response.text = [NSString stringWithFormat:@"The timer will go off in %@.", secondString];
                    }
                }
                else
                {
                    Understood = false;
                    self.response.text = @"There seems to be no timer active at the moment.";
                }
                //self.timer = [[MobileTimer alloc] init];
            }
            else
            {
                Understood = false;
                self.response.text = @"Something went wrong. Please try again later.";
            }
        }
        else
        {
            Understood = false;
            self.response.text = @"Something went wrong. Please try again later.";
        }/
    }*/
    else if ([self string:input contains:@"time"])
    {
        [self respondTo:@"what's the time"];
        return;
    }
    else if ([self string:input contains:@"weather"])
    {
        [self respondTo:@"what's the weather outside"];
        return;
    }
    else if ([self string:input contains:@"date"] || [self string:input contains:@"day"])
    {
        [self respondTo:@"what's today's date"];
        return;
    }
    else if ([self string:input contains:@"degrees"])
    {
        [self respondTo:@"what's the temperature"];
        return;
    }
    else if ([self string:input contains:@"dead body"] || ([self string:input contains:@"body"] && [self string:input contains:@"body"]))
    {
        self.response.text = @"I used to know the answer to this...";
    }
    else if ([self string:input contains:@"meaning of life"])
    {
        [self respondTo:@"what is the meaning of life"];
        return;
    }
    else if ([self string:input contains:@"what can you do"])
    {
        self.response.text = @"I can define words, do math, open apps, tell the time and the weather, control music playback, and tell stories and jokes!";
    }
    else if ([self string:input contains:@"gay"] || [self string:input contains:@"lesbian"] || [self string:input contains:@"trans"] || [self string:input contains:@"straight"] || [self string:input contains:@"bisexual"] || [self string:input contains:@"gender"] || [self string:input contains:@"orientation"])
    {
        self.response.text = @"As your personal assistant, I don't have any sexual orientation. However, despite me not having a biological gender, you may refer to me as female.";
    }
    else if ([self string:input contains:@"bye"] || [self string:input contains:@"have a nice day"] || [self string:input contains:@"see y"])
    {
        self.response.text = [NSString stringWithFormat:@"See you later, %@!", name];
    }
    else if ([self string:input contains:@"are you ok"])
    {
        self.response.text = @"Yes, I am very well okay. What do you have on your mind today?";
    }
    else if ([self string:input contains:@"how are you"] || [self string:input contains:@"how do you do"] || [self string:input contains:@"how's it going"])
    {
        self.response.text = @"I'm doing quite good, thanks for asking!";
    }
    else if ([self string:input contains:@"hey siri"] || [self string:input contains:@"hey toyota"])
    {
        self.response.text = @"How can I help you?";
        if ([self string:input contains:@"hey toyota"])
        {
            toyotaMode = YES;
        }
    }
    else if ([self string:input contains:@"hello"] || ([self string:input contains:@"hi"] && ![self string:input contains:@"shit"])|| [self string:input contains:@"hey"])
    {
        self.response.text = [NSString stringWithFormat:@"Hi there, %@.", name];
    }
    else if ([self string:input contains:@"siri"])
    {
        self.response.text = @"Yes?";
    }
    else
    {
        self.response.text = @"I'm not sure I understand.";
        Understood = false;
    }
    if (Understood)
    {
        AudioServicesPlaySystemSound(1111);
    }
    else
    {
        AudioServicesPlaySystemSound(1115);
    }
    /*if (UIAccessibilityIsVoiceOverRunning())
    {
        UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, self.response.text);
    }
    else
    {
        NSLog(@"Voice responses not enabled");
    }*/
    if (!voiceFeedback)//[voiceFeedback isEqualToString:@"Never"])//NSClassFromString(@"AVSpeechSynthesizer"))
    {
        NSLog(@"Voice responses not enabled");
    }
    else
    {
        NSBundle *bundle = [NSBundle bundleWithPath:@"/System/Library/PrivateFrameworks/VoiceServices.framework"];
        if ([bundle load])
        {
            Class VSSpeechSynthesizer = NSClassFromString(@"VSSpeechSynthesizer");
            if (VSSpeechSynthesizer)
            {
                self.synthesizer = [[VSSpeechSynthesizer alloc] init];
                [self.synthesizer startSpeakingString:self.response.text toURL:nil withLanguageCode:@"en-US"];
            }
            else
            {
                NSLog(@"Can't pronounce");
            }
        }
        else
        {
            NSLog(@"Can't pronounce");
        }
    }
    if ([input hasPrefix:@"repeat after me"])
    {
        return;
    }
    if ([self.response.text hasPrefix:@"Opening "] && [self.response.text hasSuffix:@"..."])
    {
        NSString *requestedApp = [input substringFromIndex:5];
        if ([input hasPrefix:@"launch "])
        {
            requestedApp = [requestedApp substringFromIndex:2];
        }
        if ([self isAppInstalled:requestedApp])
        {
            [[UIApplication sharedApplication] openURL:[NSURL URLWithString:[self getURLFromApp:requestedApp]]];
        }
    }
    else if ([input hasPrefix:@"define "])//[self.response.text hasPrefix:@"Looking up the definition of '"] && [self.response.text hasSuffix:@"'..."])
    {
        NSString *toDefine = [input substringFromIndex:7];
        if ([UIReferenceLibraryViewController dictionaryHasDefinitionForTerm:toDefine])
        {
            UIReferenceLibraryViewController *dictionary = [[UIReferenceLibraryViewController alloc] initWithTerm:toDefine];
            [self presentViewController:dictionary animated:true completion:nil];
        }
    }
    else if (([input hasPrefix:@"tweet "] || [input hasPrefix:@"tweet: "] || [self string:input contains:@"tweet"]) && [self string:self.response.text contains:@"Your tweet is ready! Send?"] && [SLComposeViewController isAvailableForServiceType:SLServiceTypeTwitter])
    {
        NSString *tweetText = @"";
        if ([input hasPrefix:@"tweet"] && [input length] > 5)
        {
            tweetText = [request substringFromIndex:6];
        }
        if ([input hasPrefix:@"tweet: "])
        {
            tweetText = [tweetText substringFromIndex:1];
        }
        SLComposeViewController *tweet = [SLComposeViewController composeViewControllerForServiceType:SLServiceTypeTwitter];
        [tweet setInitialText:tweetText];
        [tweet setCompletionHandler:^(SLComposeViewControllerResult result)
         {
             if (result == SLComposeViewControllerResultDone)
             {
                 self.response.text = @"Sending tweet to the net...";
             }
             [self dismissViewControllerAnimated:YES completion:nil];
         }];
        [self presentViewController:tweet animated:YES completion:nil];
    }
    else if (([input hasPrefix:@"post "] || [input hasPrefix:@"post: "] || ([self string:input contains:@"post"] && [self string:input contains:@"facebook"])) && [self string:self.response.text contains:@"Your Facebook post is ready! Send?"] && [SLComposeViewController isAvailableForServiceType:SLServiceTypeFacebook])
    {
        NSString *tweetText = @"";
        if ([input hasPrefix:@"post"] && [input length] > 4)
        {
            tweetText = [request substringFromIndex:5];
        }
        if ([input hasPrefix:@"post: "])
        {
            tweetText = [tweetText substringFromIndex:1];
        }
        SLComposeViewController *tweet = [SLComposeViewController composeViewControllerForServiceType:SLServiceTypeFacebook];
        [tweet setInitialText:tweetText];
        [tweet setCompletionHandler:^(SLComposeViewControllerResult result)
         {
             if (result == SLComposeViewControllerResultDone)
             {
                 self.response.text = @"Posting your thoughts to the net...";
             }
             [self dismissViewControllerAnimated:YES completion:nil];
         }];
        [self presentViewController:tweet animated:YES completion:nil];
    }
    else if ([self.response.text isEqualToString:@"OK, here's an episode of Smosh you might like!"])
    {
        if ([self isAppInstalled:@"YouTube"])
        {
            [[UIApplication sharedApplication] openURL:[NSURL URLWithString:smoshURL]];
        }
    }
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (NSMutableDictionary *)getURLApps
{
    NSMutableDictionary *dih = [NSMutableDictionary new];
    dih[@"youtube://"] = @"YouTube";
    dih[@"about:blank"] = @"Safari";
    dih[@"googlemaps://"] = @"Google Maps";
    dih[@"maps://"] = @"Maps";
    dih[@"itms://"] = @"iTunes";
    dih[@"photos-redirect://"] = @"Photos";
    dih[@"music://"] = @"Music";
    dih[@"videos://"] = @"Videos";
    dih[@"shoebox://"] = @"Passbook";
    dih[@"mailto:"] = @"Mail";
    dih[@"sms://"] = @"Messages";
    dih[@"x-apple-reminder://"] = @"Reminders";
    dih[@"calshow://"] = @"Calendar";
    dih[@"itms-apps://"] = @"App Store";
    dih[@"pcast://"] = @"Podcasts";
    dih[@"angrybirds://"] = @"Angry Birds";
    dih[@"prefs://"] = @"Settings";
    dih[@"weather://"] = @"Weather";
    dih[@"stocks://"] = @"Stocks";
    dih[@"clock-worldclock://"] = @"Clock";
    dih[@"cydia://"] = @"Cydia";
    dih[@"activator://"] = @"Activator";
    dih[@"ifile:///var/"] = @"iFile";
    dih[@"fb://"] = @"Facebook";
    dih[@"tweetie://"] = @"Twitter";
    dih[@"alienblue://"] = @"Alien Blue";
    dih[@"ebay://"] = @"eBay";
    dih[@"googlechrome://"] = @"Chrome";
    dih[@"gamecenter://"] = @"Game Center";
    dih[@"angrybirds-seasons://"] = @"Angry Birds Seasons";
    dih[@"angrybirds-rio://"] = @"Angry Birds Rio";
    dih[@"crystal-350007://"] = @"Angry Birds Lite";
    dih[@"doodlejump://"] = @"Doodle Jump";
    return dih;
}

- (NSString *)getURLFromApp:(NSString *)app
{
    //NSString *app = [appName lowercaseString];
    if ([self string:app contains:@"youtube"])
    {
        return @"youtube://";
    }
    else if ([self string:app contains:@"safari"])
    {
        return @"about:blank";
    }
    else if ([self string:app contains:@"google map"])
    {
        return @"googlemaps://";
    }
    else if ([self string:app contains:@"map"])
    {
        return @"maps://";
    }
    else if ([self string:app contains:@"itunes"])
    {
        return @"itms://";
    }
    else if ([self string:app contains:@"photo"])
    {
        return @"photos-redirect://";
    }
    else if ([self string:app contains:@"music"])
    {
        return @"music://";
    }
    else if ([self string:app contains:@"video"])
    {
        return @"videos://";
    }
    else if ([self string:app contains:@"passbook"])
    {
        return @"shoebox://";
    }
    else if ([self string:app contains:@"mail"])
    {
        return @"mailto:";
    }
    else if ([self string:app contains:@"message"])
    {
        return @"sms://";
    }
    else if ([self string:app contains:@"reminder"])
    {
        return @"x-apple-reminder://";
    }
    else if ([self string:app contains:@"calendar"] || [self string:app contains:@"ical"])
    {
        return @"calshow://";
    }
    else if ([self string:app contains:@"app store"])
    {
        return @"itms-apps://";
    }
    else if ([self string:app contains:@"podcast"])
    {
        return @"pcast://";
    }
    else if ([self string:app contains:@"angry birds"])
    {
        if ([self string:app contains:@"seasons"])
        {
            return @"angrybirds-seasons://";
        }
        else if ([self string:app contains:@"rio"])
        {
            return @"angrybirds-rio://";
        }
        else if ([self string:app contains:@"lite"])
        {
            return @"crystal-350007://";
        }
        return @"angrybirds://";
    }
    else if ([self string:app contains:@"settings"])
    {
        return @"prefs://";
    }
    else if ([self string:app contains:@"weather"])
    {
        return @"weather://";
    }
    else if ([self string:app contains:@"stock"])
    {
        return @"stocks://";
    }
    else if ([self string:app contains:@"clock"])
    {
        return @"clock-worldclock://";
    }
    else if ([self string:app contains:@"game center"])
    {
        return @"gamecenter://";
    }
    else if ([self string:app contains:@"cydia"])
    {
        return @"cydia://";
    }
    else if ([self string:app contains:@"ifile"])
    {
        return @"ifile:///var/";
    }
    else if ([self string:app contains:@"activator"])
    {
        return @"activator://";
    }
    else if ([self string:app contains:@"facebook"])
    {
        return @"fb://";
    }
    else if ([self string:app contains:@"alien blue"] || [self string:app contains:@"reddit"])
    {
        return @"alienblue://";
    }
    else if ([self string:app contains:@"ebay"])
    {
        return @"ebay://";
    }
    else if ([self string:app contains:@"chrome"])
    {
        return @"googlechrome://";
    }
    else if ([self string:app contains:@"twitter"] || [self string:app contains:@"tweetie"])
    {
        return @"tweetie://";
    }
    /*else if ([self string:app contains:@"camera"])
    {
        return 
    }*/
    else if ([self string:app contains:@"doodle jump"])
    {
        return @"doodlejump://";
    }
    return @"";
}

- (BOOL)isAppInstalled:(NSString *)app
{
    if ([[self getURLFromApp:app] isEqualToString:@""])
    {
        return NO;
    }
    else if ([[UIApplication sharedApplication] canOpenURL:[NSURL URLWithString:[self getURLFromApp:app]]])
    {
        return YES;
    }
    else
    {
        return NO;
    }
}

- (void)playCancelSound
{
    if (self.textField.enabled)
    {
        NSLog(@"Cancel sound");
        AudioServicesPlaySystemSound(1112);
    }
}

- (void)playListenSound
{
    if (self.textField.enabled)
    {
        NSLog(@"Listen sound");
        AudioServicesPlaySystemSound(1110);
    }
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    timer = [[UILocalNotification alloc] init];
    if (![[[NSUserDefaults standardUserDefaults] valueForKey:@"pronounce"] isEqual: @(YES)] && ![[[NSUserDefaults standardUserDefaults] valueForKey:@"pronounce"] isEqual: @(NO)])
    {
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"pronounce"];
    }
    if (![[[UIDevice currentDevice] systemVersion] hasPrefix:@"6."])//![[[UIDevice currentDevice] systemVersion] hasPrefix:@"6."]
    {
        if (NSClassFromString(@"AVSpeechSynthesizer") && ((![[self deviceModel] isEqualToString:@"iPhone 4"] && ![[self deviceModel] isEqualToString:@"iPad 2"]) || NSClassFromString(@"SFSpeechRecognizer")))
        {
            UILocalNotification *no = [UILocalNotification new];
            no.alertBody = @"iOS version too new";
            no.fireDate = [NSDate date];
            [[UIApplication sharedApplication] scheduleLocalNotification:no];
            exit(7);
        }
        self.bg.hidden = true;
        [self.button setImage:[UIImage imageNamed:@"ios7mic"] forState:UIControlStateNormal];
        [self.button setBackgroundImage:[UIImage imageNamed:@"ios7mic"] forState:UIControlStateNormal];
        self.width.constant = 40;
    }
    else
    {
        self.bg.hidden = false;
        [self.button setImage:[UIImage imageNamed:@"ios6siriicon"] forState:UIControlStateNormal];
        [self.button setBackgroundImage:[UIImage imageNamed:@"ios6siriicon"] forState:UIControlStateNormal];
        self.width.constant = 78;
    }
    if ([self string:[self deviceModel] contains:@"(unsupported)"])
    {
        UILocalNotification *no = [UILocalNotification new];
        no.alertBody = @"Device too old";
        no.fireDate = [NSDate date];
        [[UIApplication sharedApplication] scheduleLocalNotification:no];
        exit(1);
    }
    //
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self selector:@selector(playCancelSound) name:UIApplicationWillResignActiveNotification object:nil];
    [center addObserver:self selector:@selector(playListenSound) name:UIApplicationDidBecomeActiveNotification object:nil];
	// Do any additional setup after loading the view, typically from a nib.
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

- (IBAction)click:(id)sender
{
    self.response.hidden = true;
    self.textField.enabled = true;
    self.textField.text = @"";
    //self.button.enabled = false;
    AudioServicesPlaySystemSound(1110);
    [self.button removeTarget:self action:@selector(click:) forControlEvents:UIControlEventTouchUpInside];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField
{
    self.response.hidden = false;
    textField.enabled = false;
    [self respondTo:textField.text];
    [self.button addTarget:self action:@selector(click:) forControlEvents:UIControlEventTouchUpInside];
    [textField resignFirstResponder];
    return YES;
}

@end
