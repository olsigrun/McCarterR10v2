using R10.Core.Identity;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSValuationViewModel
    {
        public int DMSValId { get; set; }
        public int DMSId { get; set; }        
        public CPiEntityType ReviewerType { get; set; }
        public int? ReviewerId { get; set; }
        public string ReviewerName { get; set; }

        public int ValId { get; set; }
        
        public string Category { get; set; }
        
        public int RateId { get; set; }

        [Display(Name = "Rating")]        
        public string Rating { get; set; }

        [Display(Name = "Value/Weight")]
        public string Weight { get; set; }

        [Display(Name = "Remarks")]
        public string Remarks { get; set; }

        [Display(Name = "Rating Date")]
        public DateTime? RatingDate { get; set; }

        public byte[] tStamp { get; set; }

        public bool CategoryInUse { get; set; }
        public bool RatingInUse { get; set; }
        public string RatingSystem { get; set; }
    }

    public class DMSValuationSpreadSheetViewModel
    {
        //CHANGING THE ORDER HERE WILL AFFECT THE SPREADSHEET DISPLAY
        public string ReviewerName { get; set; }

        public string Category { get; set; }

        [Display(Name = "Rating")]
        public string? Rating { get; set; }

        [Display(Name = "Value/Weight")]
        public string? Weight { get; set; }

        [Display(Name = "Remarks")]
        public string? Remarks { get; set; }

        [Display(Name = "Rating Date")]
        public DateTime? RatingDate { get; set; }

        //BELOW ARE ALL HIDDEN ON THE SPREADSHEET DISPLAY
        public string? RatingSystem { get; set; }
        public bool CategoryInUse { get; set; }
        public bool RatingInUse { get; set; }

        public int DMSValId { get; set; }
        public int DMSId { get; set; }
        public CPiEntityType ReviewerType { get; set; }
        public int? ReviewerId { get; set; }
        public int? RateId { get; set; }
        public int? ValId { get; set; }

        public List<DMSValuationSpreadSheetRatingOpt>? RatingOpts { get; set; }

        public string? UserId { get; set; }

        public bool CanEdit { get; set; }

    }

    public class DMSValuationSpreadSheetRatingOpt
    {
        public int? RateId { get; set; }
        public string? Rating { get; set; }
        public string? WeightMin { get; set; }
        public string? WeightMax { get; set; }
    }
}
