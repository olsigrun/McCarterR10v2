using R10.Core.Entities.GeneralMatter;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMOtherPartyViewModel : GMOtherParty
    {
        public string? CountryName { get; set; }
        public string? POCountryName { get; set; }
    }
}
