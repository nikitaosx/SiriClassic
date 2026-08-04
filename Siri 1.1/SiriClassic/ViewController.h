//
//  ViewController.h
//  SiriClassic
//
//  Created by Nikita on 7/21/26.
//  Copyright (c) 2026 Nikita. All rights reserved.
//

#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>

@interface ViewController : UIViewController
@property (weak, nonatomic) IBOutlet UITextField *textField;
@property (weak, nonatomic) IBOutlet UILabel *response;
@property (weak, nonatomic) IBOutlet UIButton *button;
@property (weak, nonatomic) IBOutlet UIImageView *bg;
@property (strong, nonatomic) id synthesizer;
//@property (strong, nonatomic) id timer;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *width;

@end
