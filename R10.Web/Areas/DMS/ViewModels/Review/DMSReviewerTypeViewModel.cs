using Microsoft.Extensions.Localization;
using R10.Core.Identity;
using R10.Web.Extensions;
using R10.Web.Models;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.DMS.ViewModels
{
    public class DMSReviewerTypeViewModel
    {
        public CPiEntityType EntityType { get; set; }
        public string EntityName { get; set; }

        public static List<DMSReviewerTypeViewModel> BuildList(IStringLocalizer<SharedResource> localizer)
        {
            return new List<DMSReviewerTypeViewModel>{
                new DMSReviewerTypeViewModel { EntityType = CPiEntityType.ContactPerson, EntityName = CPiEntityType.ContactPerson.GetDisplayName() },
                new DMSReviewerTypeViewModel { EntityType = CPiEntityType.Inventor, EntityName = CPiEntityType.Inventor.GetDisplayName() }
            };
        }

        public static DMSReviewerTypeViewModel GetDefault(IStringLocalizer<SharedResource> localizer)
        {
            return new DMSReviewerTypeViewModel { EntityType = CPiEntityType.ContactPerson, EntityName = CPiEntityType.ContactPerson.GetDisplayName() };
        }
    }
}
