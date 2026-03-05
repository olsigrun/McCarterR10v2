using R10.Core.Entities.Shared;
using System;
using System.Collections.Generic;
using System.Text;

namespace R10.Core.Entities.ForeignFiling
{
    public class FFSetting : DefaultSetting
    {
        //CHECKBOX DEFAULTS
        //instructions
        public bool IsInstrxIncludeInstructedChecked { get; set; }      //Include instructed in Instructions screen
        //portfolio review
        public bool IsPortfolioIncludeInstructedChecked { get; set; }   //Include instructed in Portfolio review screen
        //action closing
        public bool IsConfirmChecked { get; set; }      //Confirmation letter
        public bool IsAgentRespChecked { get; set; }    //Agent responsibility letter
        public bool IsStatusUpdateChecked { get; set; } //Status update

        //REMINDER SETTINGS
        public bool HasInstructByDate { get; set; } //Show Instruct By Date when sending reminders
        public bool IsInstructByDateRequired { get; set; } //Instruct By Date required field validation

        //CLIENT SETTINGS
        //override in client rms settings tab
        public bool HasConfirmation { get; set; }   //Send Confirmation Letter to clients on instructions sent to CPI    

        //AGENT SETTINGS
        //override in agent rms settings tab
        public bool HasAgentResp { get; set; }      //Generate Agent Responsibility Letter

        //CLIENT REFERENCE SETTINGS
        public bool HasClientRef { get; set; }      //Show Client Reference Number.

        //PORTFOLIO REVIEW AND REMINDERS SETTINGS
        public bool PortfolioHasClientRef { get; set; }     //(HasClientRefRem) Show Client Reference Number in Reminders/Portfolio Review.
        public bool PortfolioHasRemarks { get; set; }       //(HasTicklerRemarks) Allow ClientInstrxRemarks in Portfolio Review

        //COVER LETTER DEFAULTS
        public string ReminderCoverLetter { get; set; } = "Foreign Filing Reminder";               //Default reminder cover letter
        public string ClientConfirmationCoverLetter { get; set; } = "Foreign Filing Confirmation"; //Default client confirmation cover letter
        public string AgentConfirmationCoverLetter { get; set; } = "Foreign Filing Agent Responsibility";  //Default agent responsibilty confirmation cover letter

        //NOTIFICATION EMAIL SETUP NAMES
        public string InstructionNotification { get; set; } = "Foreign Filing Instruction Notification";                   //Instruction notification email
        public string ClearedInstructionNotification { get; set; } = "Cleared Foreign Filing Instruction Notification";    //Blank instruction notification email

        //DECISION MAKER ACCOUNT SETTINGS
        public string DecisionMakerNotification { get; set; }           //Default new user account notification email.
                                                                        //Use NewPasswordNotification if blank/not found.
                                                                        //Use TemporaryPasswordNotification if blank/not found and DecisionMakerRequireChangePassword=true
        public bool DecisionMakerRequireChangePassword { get; set; }    //Require new decision maker to change password on first login.
    }
}
