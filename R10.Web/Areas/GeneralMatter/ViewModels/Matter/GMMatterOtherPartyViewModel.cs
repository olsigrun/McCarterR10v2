using R10.Core.Entities;
using R10.Core.Entities.GeneralMatter;
using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMMatterOtherPartyViewModel : GMMatterOtherParty
    {
        [Display(Name = "Contact Person")]
        public string? ContactPerson { get; set; }
    }
}
