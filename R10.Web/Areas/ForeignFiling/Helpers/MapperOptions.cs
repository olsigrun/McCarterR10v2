using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Areas.ForeignFiling.Helpers
{
    public class MapperOptions
    {
        public MapperOptions()
        {
        }

        public MapperOptions(bool isProductsOn, bool isLicenseesOn, bool isPatentScoreOn)
        {
            IsProductsOn = isProductsOn;
            IsLicenseesOn = isLicenseesOn;
            IsPatentScoreOn = isPatentScoreOn;
        }

        public bool IsProductsOn { get; set; }
        public bool IsLicenseesOn { get; set; }
        public bool IsPatentScoreOn { get; set; }
    }
}
