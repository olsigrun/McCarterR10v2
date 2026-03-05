using R10.Core.Entities.Shared;
using R10.Core.Identity;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Text;

namespace R10.Core.Entities.DMS
{
    public class DMSSetting : DefaultSetting
    {
        public bool IsRatingOn { get; set; }

        public bool IsActionOn { get; set; }

        //TODO: OPTION TO DISABLE REVIEWS OR JUST HIDE TAB?
        public bool IsReviewerTabOn { get; set; }

        public bool IsInventorInitialOn { get; set; }

        //VALID OPTIONS:
        //1 - Client (DEFAULT)
        //3 - Owner
        public CPiEntityType ReviewerEntityType { get; set; }

        public bool IsDefaultInventorInitialOn { get; set; }
        public bool IsDefaultReviewerOn { get; set; }

        [Display(Description = "Preview", GroupName = "Modules")]
        public bool IsPreviewOn { get; set; }

        public string? InitialReviewStatus { get; set; }
        public string? FinalReviewStatus { get; set; }
        public string? SignatureStatus { get; set; }
        public string? UnderReviewStatus { get; set; }

        public bool IsPreviewTabOn { get; set; }
    }
}
