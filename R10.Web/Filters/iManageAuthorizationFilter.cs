using Microsoft.AspNetCore.Http.Extensions;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.Extensions.Options;
using R10.Core.Entities.Shared;
using R10.Core.Helpers;
using R10.Web.Extensions;
using R10.Web.Services;
using R10.Web.Services.iManage;

namespace R10.Web.Filters
{
    public class iManageAuthorizationFilter : Attribute, IAsyncAuthorizationFilter
    {
        public async Task OnAuthorizationAsync(AuthorizationFilterContext context)
        {
            var authProvider = (IiManageAuthProvider?)context.HttpContext.RequestServices.GetService(typeof(IiManageAuthProvider));
            var request = context.HttpContext.Request;
            var user = context.HttpContext.User;
            
            if (authProvider != null && user.GetDocumentStorageOption() == DocumentStorageOptions.iManage)
            {
                var authFlow = authProvider.GetAuthenticationFlow();
                if (await authProvider.IsTokenExpired(authFlow))
                {
                    if (request.IsAjax())
                        context.Result = new UnauthorizedResult();
                    else
                        //redirect user to login page when using auth code flow (interactive)
                        context.Result = new RedirectToActionResult("Auth", "iManage", new { returnUrl = request.GetEncodedPathAndQuery() });
                }
            }
        }
    }
}
