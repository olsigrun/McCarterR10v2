using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Api.Models
{
    public class TrademarkCriteria : ApiCriteria
    {
        public string? AppNumber { get; set; }
        public string? RegNumber { get; set; }

        public override bool IsValid()
        {
            //required criteria
            if (StartDate == null && EndDate == null && string.IsNullOrEmpty(AppNumber) && string.IsNullOrEmpty(RegNumber))
            {
                ErrorMessage = "Required criteria not found.";
                return false;
            }

            return base.IsValid();
        }

        public override List<QueryFilterViewModel> ToQueryFilter()
        {
            var filters = new List<QueryFilterViewModel>();

            if (StartDate != null)
                filters.Add(new QueryFilterViewModel() { Property = "LastUpdateFrom", Value = StartDate.FormatToSave() });

            if (EndDate != null)
                filters.Add(new QueryFilterViewModel() { Property = "LastUpdateTo", Value = EndDate.FormatToSave() });

            if (!string.IsNullOrEmpty(AppNumber))
                filters.Add(new QueryFilterViewModel() { Property = "AppNumber", Value = AppNumber });

            if (!string.IsNullOrEmpty(RegNumber))
                filters.Add(new QueryFilterViewModel() { Property = "RegNumber", Value = RegNumber });

            return filters;
        }
    }
}

