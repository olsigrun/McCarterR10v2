using System.Collections.Generic;

namespace R10.Web.Areas.Clearance.ViewModels
{
    public class TmcClearanceCountryViewModel : TmcClearanceCountryEntity
    {
        public List<TmcClearanceCountry> CountryList;
    }

    public class TmcClearanceCountryParameters : TmcClearanceCountryEntity
    {
        public string SelectedCountries { get; set; }
    }

    public class TmcClearanceCountryEntity
    {
        public int TmcId { get; set; }
        public string AreaFieldName { get; set; }
    }

    public class TmcClearanceCountry
    {
        public string Country { get; set; }
        public string CountryName { get; set; }
    }
}