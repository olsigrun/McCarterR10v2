using R10.Core.Entities;
using R10.Core.Identity;
using R10.Web.Helpers;
using R10.Web.Areas.Shared.ViewModels;
using R10.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;
using R10.Core.Entities.MailDownload;

namespace R10.Web.Areas.Admin.Helpers
{
    public static class AdminQueryableExtensions
    {
        public static IQueryable<CPiUser> AddCriteria(this IQueryable<CPiUser> cpiUser, List<QueryFilterViewModel> mainSearchFilters)
        {
            var userStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "UserStatus");
            if (userStatus != null)
            {
                cpiUser = cpiUser.Where(u => u.Status == (CPiUserStatus)int.Parse(userStatus.Value));
                mainSearchFilters.Remove(userStatus);
            }

            var userType = mainSearchFilters.FirstOrDefault(f => f.Property == "UserType");
            if (userType != null)
            {
                cpiUser = cpiUser.Where(u => u.UserType == (CPiUserType)int.Parse(userType.Value));
                mainSearchFilters.Remove(userType);
            }

            var fullName = mainSearchFilters.FirstOrDefault(f => f.Property == "FullName");
            if (fullName != null)
            {
                cpiUser = cpiUser.Where(u => EF.Functions.Like(string.Concat(u.FirstName, " ", u.LastName), fullName.Value));
                mainSearchFilters.Remove(fullName);
            }

            var systemId = mainSearchFilters.FirstOrDefault(f => f.Property == "SystemId");
            if (systemId != null)
            {
                cpiUser = cpiUser.Where(u => u.CPiUserSystemRoles.Any(usr => EF.Functions.Like(usr.SystemId, systemId.Value)));
                mainSearchFilters.Remove(systemId);
            }

            var roleId = mainSearchFilters.FirstOrDefault(f => f.Property == "RoleId");
            if (roleId != null)
            {
                cpiUser = cpiUser.Where(u => u.CPiUserSystemRoles.Any(usr => EF.Functions.Like(usr.RoleId, roleId.Value)));
                mainSearchFilters.Remove(roleId);
            }

            var respOffice = mainSearchFilters.FirstOrDefault(f => f.Property == "RespOffice");
            if (respOffice != null)
            {
                cpiUser = cpiUser.Where(u => u.CPiUserSystemRoles.Any(usr => EF.Functions.Like(usr.RespOffice, respOffice.Value)));
                mainSearchFilters.Remove(respOffice);
            }

            var group = mainSearchFilters.FirstOrDefault(f => f.Property == "Group");
            if (group != null)
            {
                cpiUser = cpiUser.Where(u => u.CPiUserGroups.Any(g => EF.Functions.Like(g.CPiGroup.Name, group.Value)));
                mainSearchFilters.Remove(group);
            }

            if (mainSearchFilters.Any())
                cpiUser = QueryHelper.BuildCriteria<CPiUser>(cpiUser, mainSearchFilters);

            return cpiUser;
        }

        public static IQueryable<CPiMenuPage> AddCriteria(this IQueryable<CPiMenuPage> menuPage, List<QueryFilterViewModel> mainSearchFilters)
        {
            var area = mainSearchFilters.FirstOrDefault(f => f.Property == "Area");
            if (area != null)
            {
                menuPage = menuPage.Where(p => EF.Functions.Like(SqlHelper.JsonValue(p.RouteOptions, "$.area"), area.Value));
                mainSearchFilters.Remove(area);
            }

            if (mainSearchFilters.Any())
                menuPage = QueryHelper.BuildCriteria<CPiMenuPage>(menuPage, mainSearchFilters);

            return menuPage;
        }

        public static IQueryable<CPiGroup> AddCriteria(this IQueryable<CPiGroup> cpiGroup, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (mainSearchFilters.Any())
                cpiGroup = QueryHelper.BuildCriteria<CPiGroup>(cpiGroup, mainSearchFilters);

            return cpiGroup;
        }

        public static IQueryable<MailDownloadDataMap> AddCriteria(this IQueryable<MailDownloadDataMap> maps, List<QueryFilterViewModel> mainSearchFilters)
        {
            var mapName = mainSearchFilters.FirstOrDefault(f => f.Property == "AttributeName");
            if (mapName != null)
            {
                maps = maps.Where(m => EF.Functions.Like(m.Attribute.Name, mapName.Value));
                mainSearchFilters.Remove(mapName);
            }

            var pattern = mainSearchFilters.FirstOrDefault(f => f.Property == "Pattern");
            if (pattern != null)
            {
                maps = maps.Where(m => m.MapPatterns.Any(p => EF.Functions.Like(p.Pattern, pattern.Value)));
                mainSearchFilters.Remove(pattern);
            }

            if (mainSearchFilters.Any())
                maps = QueryHelper.BuildCriteria<MailDownloadDataMap>(maps, mainSearchFilters);

            return maps;
        }
    }
}
