using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Entities.Patent;
using R10.Core.Identity;
using R10.Core.Interfaces;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Extensions.ActionResults;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using R10.Web.Security;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading.Tasks;


namespace R10.Web.Areas.Patent.Controllers
{
    public class CountryApplicationBaseController: BaseController
    {

        protected readonly ICountryApplicationService _applicationService;
        protected readonly IInventionService _inventionService;
       
        public CountryApplicationBaseController(IInventionService inventionService, ICountryApplicationService applicationService)
        {
            _inventionService = inventionService;
            _applicationService = applicationService;
        }

        protected IQueryable<Invention> InventionsWithCtryApp
        {
            get
            {
                var inventions =  _inventionService.QueryableList;
                inventions = inventions.Where(i => i.CountryApplications.Any());
                return inventions;
            }
        }

        protected IQueryable<CountryApplication> CountryApplications
        {
            get
            {
                return _applicationService.CountryApplications;
            }
        }

        protected IQueryable<Invention> Inventions
        {
            get
            {
                var inventions = _inventionService.QueryableList;                
                return inventions;
            }
        }


    }
}