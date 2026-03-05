using R10.Core.Entities.AMS;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.ViewModels
{
    public class AMSMainDetailViewModel : AMSMainDetail
    {
        public int InvId { get; set; }
        public int AppId { get; set; }
        [Display(Name = "Country Name")]
        public string? CountryName { get; set; }
        public string? ClientName { get; set; }
        public string? ClientRef { get; set; }
        public string? AgentName { get; set; }
        [Display(Name = "Attorney Name")]
        public string? AttorneyName { get; set; }

        [Display(Name ="Your Status")]
        public string? PatAppStatus { get; set; }
        [Display(Name = "Your Case Type")]
        public string? PatCasetype { get; set; }
        [Display(Name = "Your Tax Schedule")]
        public string? PatTaxSchedule { get; set; }

        [Display(Name = "Source")]
        public string? AbstractSource { get; set; }
        [Display(Name = "Abstract")]
        public string? Abstract { get; set; }

        public string? TaxSchedChangeReason { get; set; }

        public bool AllowTaxScheduleEdit { get; set; }
        public bool IsDataOverride { get; set; }

        public bool HasProducts { get; set; }
        public bool HasLicensees { get; set; }

        public string? CountryApplicationRespOffice { get; set; }
    }
}
