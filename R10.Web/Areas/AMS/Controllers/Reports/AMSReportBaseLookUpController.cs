using Kendo.Mvc;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.AMS;
using R10.Core.Entities.Patent;
using R10.Core.Helpers;
using R10.Core.Interfaces;
using R10.Core.Interfaces.AMS;
using R10.Core.Services;
using R10.Web.Helpers;
using R10.Web.Security;
using R10.Web.Services;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Claims;
using System.Threading.Tasks;

namespace R10.Web.Areas.AMS.Controllers.Reports
{
    [Area("AMS"), Authorize(Policy = AMSAuthorizationPolicy.CanAccessSystem)]
    public class AMSReportBaseLookUpController : Microsoft.AspNetCore.Mvc.Controller
    {
        protected readonly IAMSDueService _amsDueService;
        private readonly ClaimsPrincipal _user;
        private readonly IMultipleEntityService<PatOwnerApp> _patOwnerAppService;
        protected readonly IChildEntityService<AMSMain, AMSProduct> _amsProductService;
        //private readonly IProductService _productService;

        protected IQueryable<AMSProjection> AMSProjections;

        public AMSReportBaseLookUpController(
            IAMSDueService amsDueService,
            ClaimsPrincipal user,
            IMultipleEntityService<PatOwnerApp> patOwnerAppService,
            IChildEntityService<AMSMain, AMSProduct> amsProductService
            //,
            //IProductService productService
        )
        {
            _amsDueService = amsDueService;
            _user = user;
            _patOwnerAppService = patOwnerAppService;
            _amsProductService = amsProductService;
            //_productService = productService;

            AMSProjections = _amsDueService.ProjectionList;
        }

        //IQueryable<AMSProjection> annuities = _amsDueService.ProjectionList;
        public async Task<IActionResult> GetCaseNumberList([DataSourceRequest] DataSourceRequest request, string property, string text, FilterType filterType)
        {
            var annuities = AMSProjections;

            var result = annuities.Where(c => c.AMSMain.CaseNumber.StartsWith(text == null ? "" : text)).Select(c => new { CaseNumber = c.AMSMain.CaseNumber }).OrderBy(c => c.CaseNumber).Distinct();

            if (request.PageSize > 0)
            {
                request.Filters.Clear();
                return Json(await result.ToDataSourceResultAsync(request));
            }

            var list = await result.ToListAsync();
            return Json(list);
        }

        public async Task<IActionResult> GetCountryList(string property, string text, FilterType filterType)
        {
            var annuities = AMSProjections;

            return Json(await annuities.Select(c => new { Country = c.AMSMain.Country, CountryName = c.AMSMain.PatCountry.CountryName}).Distinct().OrderBy(c => c.Country).ToListAsync());
        }

        public virtual async Task<IActionResult> GetClientList(string property, string text, FilterType filterType)
        {
            var annuities = AMSProjections;

            //clients = clients.BuildCriteria(property, text, filterType);
            if (_user.IsAMSIntegrated())
                return Json(await annuities.Where(o => o.AMSMain.CountryApplication != null).Select(c => new { ClientCode = c.AMSMain.CountryApplication.Invention.Client.ClientCode, ClientName = c.AMSMain.CountryApplication.Invention.Client.ClientName })
                    .Union(annuities.Where(o => o.AMSMain.CountryApplication == null).Select(c => new { ClientCode = c.AMSMain.CPIClient, ClientName = c.AMSMain.Client.ClientName })).Where(c => c.ClientCode != null && c.ClientCode!="").Distinct().OrderBy(c => c.ClientCode).ToListAsync());
            else
                return Json(await annuities.Select(c => new { ClientCode = c.AMSMain.CPIClient, ClientName = c.AMSMain.Client.ClientName }).Where(c => !String.IsNullOrWhiteSpace(c.ClientCode)).Distinct().OrderBy(c => c.ClientCode).ToListAsync());
        }

        public virtual async Task<IActionResult> GetAttorneyList(string property, string text, FilterType filterType)
        {
            var annuities = AMSProjections;
            if (_user.IsAMSIntegrated())
            {
                IList<SharedEntity> attorneyEntities = new List<SharedEntity>();
                attorneyEntities.AddRange(annuities.Where(o => o.AMSMain.CountryApplication != null).Select(c => new SharedEntity { Code = c.AMSMain.CountryApplication.Invention.Attorney1.AttorneyCode, Name = c.AMSMain.CountryApplication.Invention.Attorney1.AttorneyName }));
                attorneyEntities.AddRange(annuities.Where(o => o.AMSMain.CountryApplication != null).Select(c => new SharedEntity { Code = c.AMSMain.CountryApplication.Invention.Attorney2.AttorneyCode, Name = c.AMSMain.CountryApplication.Invention.Attorney2.AttorneyName }));
                attorneyEntities.AddRange(annuities.Where(o => o.AMSMain.CountryApplication != null).Select(c => new SharedEntity { Code = c.AMSMain.CountryApplication.Invention.Attorney3.AttorneyCode, Name = c.AMSMain.CountryApplication.Invention.Attorney3.AttorneyName }));
                attorneyEntities.AddRange(annuities.Where(o => o.AMSMain.CountryApplication != null).Select(c => new SharedEntity { Code = c.AMSMain.CountryApplication.Invention.Attorney4.AttorneyCode, Name = c.AMSMain.CountryApplication.Invention.Attorney4.AttorneyName }));
                attorneyEntities.AddRange(annuities.Where(o => o.AMSMain.CountryApplication != null).Select(c => new SharedEntity { Code = c.AMSMain.CountryApplication.Invention.Attorney5.AttorneyCode, Name = c.AMSMain.CountryApplication.Invention.Attorney5.AttorneyName }));
                attorneyEntities.AddRange(annuities.Where(o => o.AMSMain.CountryApplication == null).Select(c => new SharedEntity { Code = c.AMSMain.Attorney.AttorneyCode, Name = c.AMSMain.Attorney.AttorneyName }));

                return Json(attorneyEntities.DistinctBy(c=>c.Code).Where(c=>c.Code != null).Select(c=> new { AttorneyCode = c.Code, AttorneyName = c.Name }).OrderBy(c => c.AttorneyCode).ToList());
            }
                
            else
                return Json(await annuities.Select(c => new { AttorneyCode = c.AMSMain.CPIAttorney, AttorneyName = c.AMSMain.Attorney.AttorneyName }).Where(c => !String.IsNullOrWhiteSpace(c.AttorneyCode)).Distinct().OrderBy(c => c.AttorneyCode).ToListAsync());
        }

        public async Task<IActionResult> GetOwnerList(string property, string text, FilterType filterType)
        {
            var annuities = AMSProjections;
            if (_user.IsAMSIntegrated())
                return Json(await _patOwnerAppService.QueryableListWithEntityFilter.Where(o => o.CountryApplication.AMSMain.AnnID != null).Select(o => new { Owner = o.Owner.OwnerName })
                    .Union(annuities.Where(o => o.AMSMain.CountryApplication == null).Select(c => new { Owner = c.AMSMain.CPIOwner })).Distinct().Where(c => !String.IsNullOrWhiteSpace(c.Owner)).OrderBy(c => c.Owner).ToListAsync());
            else
                return Json(await annuities.Select(c => new { Owner = c.AMSMain.CPIOwner }).Distinct().Where(c => !String.IsNullOrWhiteSpace(c.Owner)).OrderBy(c => c.Owner).ToListAsync());
        }

        public async Task<IActionResult> GetProductList(string property, string text, string systemType, FilterType filterType, string requiredRelation = "")
        {
            var annuities = AMSProjections;
            if (_user.IsAMSIntegrated())
            {
                var productsFromPatC = annuities.Where(a => a.AMSMain.CountryApplication != null).Select(c => c.AMSMain.CountryApplication.Products.Select(p => new ProductHelper { ProductCode = p.Product.ProductCode, Product = p.Product.ProductName }));
                var productsFromPat = new List<ProductHelper>();
                foreach(var v in productsFromPatC)
                {
                    productsFromPat.AddRange(v);
                }
                var productsFromAMS = _amsProductService.QueryableList.Where(a=>a.AMSMain.CountryApplication == null).Select(c => new ProductHelper { ProductCode = c.Product.ProductCode, Product = c.Product.ProductName });
                var products = productsFromPat.Union(productsFromAMS).DistinctBy(c=>c.Product).OrderBy(c => c.Product).AsQueryable();
                //return(await products.Select(c => new { ProductCode = c.Product.ProductCode, Product = c.Product.ProductName }).OrderBy(c => c.Product).Distinct().ToListAsync());
                return Json(products.ToList());
            }
            else
                return Json(await _amsProductService.QueryableList.Select(c => new { ProductCode = c.Product.ProductCode, Product = c.Product.ProductName }).Distinct().OrderBy(c => c.Product).ToListAsync());
            
        }

        private class ProductHelper
        {
            public string? ProductCode { get;set; }
            public string? Product { get;set; }
        }

        public IActionResult GetClientInstructionList(string property, string text, FilterType filterType, int reportId)
        {
            var list = new List<InstructionClass>();
            InstructionClass noInstruction = new InstructionClass() { ClientInstructions = "[No Instruction]", ClientInstructionsCode="N" };
            InstructionClass abandon = new InstructionClass() { ClientInstructions = "Abandon", ClientInstructionsCode="A" };
            InstructionClass hold = new InstructionClass() { ClientInstructions = "Hold", ClientInstructionsCode="H" };
            InstructionClass notThisYear = new InstructionClass() { ClientInstructions = "Not this Year", ClientInstructionsCode="P" };
            InstructionClass pay = new InstructionClass() { ClientInstructions = "Pay", ClientInstructionsCode="Y" };
            list.Add(noInstruction);
            list.Add(abandon);
            list.Add(hold);
            list.Add(notThisYear);
            list.Add(pay);
            return Json(list);
        }

        private class InstructionClass
        {
            public string ClientInstructions { get; set; }
            public string ClientInstructionsCode { get; set; }
        }

        public virtual async Task<IActionResult> GetRespOfficeList(string property, string text, string systemType, FilterType filterType, string requiredRelation = "")
        {
            var annuities = AMSProjections;
            return Json(await annuities.Select(c => new { RespOffice = c.AMSMain.CPIClientCode }).Distinct().Where(c => !String.IsNullOrWhiteSpace(c.RespOffice)).OrderBy(c => c.RespOffice).ToListAsync());
        }

        public class SharedEntity
        {
            public int? Id { get; set; }
            public string? Code { get; set; }
            public string? Name { get; set; }
        }
    }
}
