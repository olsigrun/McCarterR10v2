using System.Threading.Tasks;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Authentication;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using R10.Core.Identity;
using System;
using DocumentFormat.OpenXml.Drawing.Charts;

namespace R10.Web.Services
{
    public class CPiSignInManager : SignInManager<CPiUser>
    {
        private readonly UserManager<CPiUser> _userManager;
        private readonly CPiIdentitySettings _cpiSettings;
        private readonly GraphSettings _graphSettings;

        public CPiSignInManager(UserManager<CPiUser> userManager, 
            IHttpContextAccessor contextAccessor, 
            IUserClaimsPrincipalFactory<CPiUser> claimsFactory, 
            IOptions<IdentityOptions> optionsAccessor, 
            ILogger<CPiSignInManager> logger, 
            IAuthenticationSchemeProvider schemes,
            IOptions<CPiIdentitySettings> cpiSettings, 
            IOptions<GraphSettings> graphSettings
            ) : base(userManager, contextAccessor, claimsFactory, optionsAccessor, logger, schemes, null)
        {
            _userManager = userManager;
            _cpiSettings = cpiSettings.Value;
            _graphSettings = graphSettings.Value;
        }

        private async Task<CPiSignInResult> CheckCPiUserRequirements(string loginProvider, string providerKey)
        {
            var user = await _userManager.FindByLoginAsync(loginProvider, providerKey);
            if (user == null)
            {
                return null;
            }
            return await CheckCPiUserRequirements(user, null);
        }

        private async Task<CPiSignInResult> CheckCPiUserRequirements(CPiUser user, string password)
        {
            var result = password == null ? null : await CheckPasswordSignInAsync(user, password, lockoutOnFailure: false);
            if (password == null || (result?.Succeeded ?? false))
            {
                int passwordExpireDays = _cpiSettings.Password.ExpireDays;
                int loginInactiveDays = _cpiSettings.SignIn.InactiveDays;
                var today = DateTime.Now.Date;

                if (!(today >= (user.ValidDateFrom ?? DateTime.MinValue) && today <= (user.ValidDateTo ?? DateTime.MaxValue)))
                    return CPiSignInResult.NotAllowed;
                if (user.IsPending)
                    return CPiSignInResult.Pending;
                if (!user.IsEnabled)
                    return CPiSignInResult.Disabled;
                if (user.IsEnabled && user.LastLoginDate != null && loginInactiveDays > 0 && (DateTime.Now - user.LastLoginDate).Value.Days >= loginInactiveDays)
                    return CPiSignInResult.Inactive;
                if (password != null && !(user.CannotChangePassword ?? false) && (user.LastPasswordChangeDate == null || (!(user.PasswordNeverExpires ?? false) && passwordExpireDays > 0 && (DateTime.Now - user.LastPasswordChangeDate).Value.Days >= passwordExpireDays)))
                    return CPiSignInResult.PasswordChangeRequired;
                if (user.RequiresConfirmedEmail)
                    return CPiSignInResult.ConfirmedEmailRequired;
                if (user.WebApiAccessOnly ?? false)
                    return CPiSignInResult.NotAllowed;
            }
            return null;
        }

        public async Task<CPiSignInResult> CheckWebApiUserRequirements(CPiUser user, string? password = null, bool lockoutOnFailure = false)
        {
            var result = password == null ? null : await CheckPasswordSignInAsync(user, password, lockoutOnFailure);
            if (password == null || (result?.Succeeded ?? false))
            {
                int passwordExpireDays = _cpiSettings.Password.ExpireDays;
                //int loginInactiveDays = _cpiSettings.SignIn.InactiveDays;
                var today = DateTime.Now.Date;

                if (!(today >= (user.ValidDateFrom ?? DateTime.MinValue) && today <= (user.ValidDateTo ?? DateTime.MaxValue)))
                    return CPiSignInResult.NotAllowed;
                if (user.IsPending)
                    return CPiSignInResult.Pending;
                if (!user.IsEnabled)
                    return CPiSignInResult.Disabled;
                //if (user.IsEnabled && user.LastLoginDate != null && loginInactiveDays > 0 && (DateTime.Now - user.LastLoginDate).Value.Days >= loginInactiveDays)
                //    return CPiSignInResult.Inactive;
                if (password != null && !(user.CannotChangePassword ?? false) && (user.LastPasswordChangeDate == null || (!(user.PasswordNeverExpires ?? false) && passwordExpireDays > 0 && (DateTime.Now - user.LastPasswordChangeDate).Value.Days >= passwordExpireDays)))
                    return CPiSignInResult.PasswordChangeRequired;
                //if (user.RequiresConfirmedEmail)
                //    return CPiSignInResult.ConfirmedEmailRequired;

                return CPiSignInResult.Success;
            }
            return CPiSignInResult.NotAllowed;
        }

        private async Task UpdateLastLoginDate(CPiUser user)
        {
            user.LastLoginDate = DateTime.Now;
            await _userManager.UpdateAsync(user);
        }

        private async Task UpdateUserStatus(CPiUser user, CPiUserStatus status)
        {
            user = await _userManager.FindByIdAsync(user.Id);
            if (user != null)
            {
                user.Status = status;
                await _userManager.UpdateAsync(user);
            }
        }

        public override async Task<SignInResult> PasswordSignInAsync(CPiUser user, string password, bool isPersistent, bool lockoutOnFailure)
        {
            var cpiRequirement = await CheckCPiUserRequirements(user, password);
            if (!(cpiRequirement?.Succeeded ?? true))
            {
                return cpiRequirement;
            }

            //.net 6.0 no longer calls SignInAsync
            //check result
            var result = await base.PasswordSignInAsync(user, password, isPersistent, lockoutOnFailure);
            //then update last login date if succeeded
            if (result.Succeeded)
                await UpdateLastLoginDate(user);

            return result;
        }

        public override async Task<SignInResult> ExternalLoginSignInAsync(string loginProvider, string providerKey, bool isPersistent, bool bypassTwoFactor)
        {
            var cpiRequirement = await CheckCPiUserRequirements(loginProvider, providerKey);
            if (!(cpiRequirement?.Succeeded ?? true))
            {
                return cpiRequirement;
            }

            return await base.ExternalLoginSignInAsync(loginProvider, providerKey, isPersistent, bypassTwoFactor);
        }

        public async override Task SignInAsync(CPiUser user, AuthenticationProperties authenticationProperties, string authenticationMethod = null)
        {
            await UpdateLastLoginDate(user);
            await base.SignInAsync(user, authenticationProperties, authenticationMethod);
        }

        protected async override Task<SignInResult> LockedOut(CPiUser user)
        {
            var result = await base.LockedOut(user);

            if (result.IsLockedOut && _cpiSettings.Lockout.DisableAccount && user.Status != CPiUserStatus.Disabled)
            {
                await UpdateUserStatus(user, CPiUserStatus.Disabled);
            }
            return result;
        }

        public async override Task<IEnumerable<AuthenticationScheme>> GetExternalAuthenticationSchemesAsync()
        {
            var schemes = await base.GetExternalAuthenticationSchemesAsync();
            var excludeNames = new List<string>();

            if (!string.IsNullOrEmpty(_graphSettings.Mail?.Authority))
                excludeNames.Add(_graphSettings.Mail?.ProviderName);

            if (!string.IsNullOrEmpty(_graphSettings.SharePoint?.Authority))
                excludeNames.Add(_graphSettings.SharePoint?.ProviderName);

            return schemes.Where(s => !excludeNames.Contains(s.Name));        }
    }
}
