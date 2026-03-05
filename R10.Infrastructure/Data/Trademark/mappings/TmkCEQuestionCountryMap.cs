using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using R10.Core.Entities;
using R10.Core.Entities.Trademark;
using System;
using System.Collections.Generic;
using System.Text;

namespace R10.Infrastructure.Data.Trademark.mappings
{
    public class TmkCEQuestionCountryMap : IEntityTypeConfiguration<TmkCEQuestionCountry>
    {
        public void Configure(EntityTypeBuilder<TmkCEQuestionCountry> builder)
        {
            builder.ToTable("tblTmkCEQuestionCountry");
            builder.HasIndex(c => new { c.KeyId, c.CostId }).IsUnique();
            builder.HasOne(c => c.CostEstimator).WithMany(c => c.TmkCEQuestionCountries).HasPrincipalKey(c => c.KeyId).HasForeignKey(d => d.KeyId);
        }
    }
}
