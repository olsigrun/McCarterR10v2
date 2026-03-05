using System.ComponentModel.DataAnnotations;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSReminderPreviewViewModel
    {
        [Required]
        [Display(Name = "To")]
        public string ToRecipients { get; set; }

        [Display(Name = "Cc")]
        public string? CcRecipients { get; set; }

        [Display(Name = "Bcc")]
        public string? BccRecipients { get; set; }

        [Required]
        [Display(Name = "Subject")]
        public string Subject { get; set; }

        [Required]
        [Display(Name = "Body")]
        public string Body { get; set; }

        public bool? ReceiveReminderOnline { get; set; }
        public bool? ReceiveReminderReport { get; set; }

        public List<string>? Recipients { get; set; }

        [Required]
        public string ClientCode {  get; set; }
        public string? ClientName { get; set; }

        public int ClientContactID { get; set; }
        public int ContactID { get; set; }
        public string Contact { get; set; }
        public string? ContactName { get; set; }
        public string? ContactEmail { get; set; }
        public string? ContactFirstName { get; set; }
        public string? ContactLastName { get; set; }

        public string? LanguageCulture { get; set; }
    }
}
