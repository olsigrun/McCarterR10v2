using R10.Core.Entities.DMS;
using R10.Web.Areas.Shared.ViewModels;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DisclosureDetailViewModel : DisclosureDetail
    {
        
        [StringLength(5)]
        public string AttorneyCode { get; set; }

        [StringLength(10)]
        public string ClientCode { get; set; }

        [StringLength(10)]
        public string OwnerCode { get; set; }

        public string AttorneyName { get; set; }

        public string ClientName { get; set; }

        public string OwnerName { get; set; }

        public DisclosureStatusViewModel Status { get; set; }

        public int UserInventorId { get; set; }
        public bool IsUserDefaultInventor { get; set; }

        public double? AverageRating { get; set; }


        [NotMapped]
        public List<DMSQuestionTabViewModel> DMSQuestionTabList { get; set; }

        public DetailPagePermission DMSActionPagePermission { get; set; }               // action has different permission setting than the main disclosure record

        [NotMapped]
        public List<StepperStatusViewModel> StatusStepperList { get; set; }

        [NotMapped]
        public string? OldDisclosureStatus { get; set;}
    }

    
}
