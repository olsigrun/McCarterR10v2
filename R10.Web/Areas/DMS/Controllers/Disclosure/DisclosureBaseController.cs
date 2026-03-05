using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R9.Core;
using R9.Core.DTOs;
using R9.Core.Entities;
using R9.Core.Entities.DMS;
using R9.Core.Helpers;
using R9.Core.Identity;
using R9.Core.Interfaces;
using R9.Core.Interfaces.DMS;
using R9.Web.Areas.DMS.ViewModels;
using R9.Web.Extensions;
using R9.Web.Extensions.ActionResults;
using R9.Web.Helpers;
using R9.Web.Interfaces;
using R9.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading.Tasks;


namespace R9.Web.Areas.DMS.Controllers
{
    public class DisclosureBaseController: BaseController
    {
        protected readonly IDisclosureService _disclosureService;

        public DisclosureBaseController(IDisclosureService disclosureService)
        {
            _disclosureService = disclosureService;
        }

        protected IQueryable<Disclosure> Disclosures
        {
            get
            {
                var entityFilterParam = User.GetEntityFilterParam();
                return _disclosureService.GetFilteredDisclosures(entityFilterParam);
            }
        }

        protected IQueryable<T> AddDisclosureEntityFilter<T>(IQueryable<T> list, string childCollection,
            bool hasEntityFilter)
        {
            var userIdentifier = User.GetUserIdentifier();
            var entityFilterType = User.GetEntityFilterType();
            Expression predicate = null;

            if (hasEntityFilter)
            {
                predicate = _disclosureService.EntityFilter(userIdentifier, entityFilterType);
            }

            list = AddChildFilter(list, childCollection, predicate);
            return list;
        }
    }
}
