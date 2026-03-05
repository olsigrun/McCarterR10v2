using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using System;
using System.Collections.Generic;
using System.Text;

namespace R10.Infrastructure.Data.Trademark.mappings
{
    public class TmkCECountryCostMap : IEntityTypeConfiguration<TmkCECountryCost>
    {
        public void Configure(EntityTypeBuilder<TmkCECountryCost> builder)
        {
            builder.ToTable("tblTmkCECountryCost");
            builder.HasKey("CostId");
            builder.HasIndex(c => new { c.Description }).IsUnique();            
            builder.HasOne(c => c.TmkCECountrySetup).WithMany(c =>c.TmkCECountryCosts).HasPrincipalKey(c => c.CECountryId).HasForeignKey(d => d.CECountryId);
            builder.HasMany(g => g.TmkCEQuestionCountries).WithOne(q => q.TmkCECountryCost).HasForeignKey(q => q.CostId).HasPrincipalKey(g => g.CostId);
        }
    }
}
