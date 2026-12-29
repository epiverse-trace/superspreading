#' Density of the Poisson-lognormal compound distribution
#'
#' @details
#' The function is vectorised so a vector of quantiles can be input and the
#' output will have an equal length.
#'
#' @param x A `number` for the quantile of the distribution.
#' @param meanlog A `number` for the mean of the distribution on the log scale.
#' @param sdlog A `number` for the standard deviation of the distribution on
#'   the log scale.
#'
#' @return A `numeric` vector of the density of the Poisson-lognormal
#'   distribution.
#' @export
#'
#' @examples
#' dpoislnorm(x = 10, meanlog = 1, sdlog = 2)
#' dpoislnorm(x = 1:10, meanlog = 1, sdlog = 2)
dpoislnorm <- Vectorize(function(x, meanlog, sdlog) {
  # cannot input check with asserts due to {fitdistrplus}

  # log-normal density of lambda, for u = log(lambda)
  out <- .dpois_mixture(
    x = x,
    log_mixing = function(u) {
      stats::dnorm(u, mean = meanlog, sd = sdlog, log = TRUE)
    },
    grad_log_mixing = function(u) (meanlog - u) / sdlog^2
  )

  out
})


#' Cumulative distribution function of the Poisson-lognormal compound
#' distribution
#'
#' @details
#' The function is vectorised so a vector of quantiles can be input and the
#' output will have an equal length.
#'
#' @param q A `number` for the quantile of the distribution.
#' @inheritParams dpoislnorm
#'
#' @return A `numeric` vector of the distribution function.
#' @export
#'
#' @examples
#' ppoislnorm(q = 10, meanlog = 1, sdlog = 2)
#' ppoislnorm(q = 1:10, meanlog = 1, sdlog = 2)
ppoislnorm <- Vectorize(function(q, meanlog, sdlog) {
  if (is.nan(q)) {
    return(NaN)
  }
  if (is.na(q)) {
    return(NA)
  }
  if (!(checkmate::test_number(q, lower = 0, finite = TRUE, null.ok = FALSE))) {
    return(0)
  }
  sum(dpoislnorm(x = seq(0, q, by = 1), meanlog = meanlog, sdlog = sdlog))
})

#' Density of the Poisson-Weibull compound distribution
#'
#' @details
#' The function is vectorised so a vector of quantiles can be input and the
#' output will have an equal length.
#'
#' @param x A `number` for the quantile of the distribution.
#' @param shape A `number` for the shape parameter of the distribution.
#' @param scale A `number` for the scale parameter of the distribution.
#'
#' @return A `numeric` vector of the density of the Poisson-Weibull
#'   distribution.
#' @export
#'
#' @examples
#' dpoisweibull(x = 10, shape = 1, scale = 2)
#' dpoisweibull(x = 1:10, shape = 1, scale = 2)
dpoisweibull <- Vectorize(function(x, shape, scale) {
  # cannot input check with asserts due to {fitdistrplus}

  # Weibull density of lambda, for u = log(lambda)
  out <- .dpois_mixture(
    x = x,
    log_mixing = function(u) {
      z <- shape * (u - log(scale))
      log(shape) + z - exp(z)
    },
    grad_log_mixing = function(u) {
      shape * (1 - exp(shape * (u - log(scale))))
    }
  )

  out
})

#' Cumulative distribution function of the Poisson-Weibull compound
#' distribution
#'
#' @details
#' The function is vectorised so a vector of quantiles can be input and the
#' output will have an equal length.
#'
#' @param q A `number` for the quantile of the distribution.
#' @inheritParams dpoisweibull
#'
#' @return A `numeric` vector of the distribution function.
#' @export
#'
#' @examples
#' ppoisweibull(q = 10, shape = 1, scale = 2)
#' ppoisweibull(q = 1:10, shape = 1, scale = 2)
ppoisweibull <- Vectorize(function(q, shape, scale) {
  if (is.nan(q)) {
    return(NaN)
  }
  if (is.na(q)) {
    return(NA)
  }
  if (!(checkmate::test_number(q, lower = 0, finite = TRUE, null.ok = FALSE))) {
    return(0)
  }
  sum(dpoisweibull(x = seq(0, q, by = 1), shape = shape, scale = scale))
})

#' Density of a Poisson compound distribution
#'
#' @description
#' Integrates the Poisson density over the distribution of its mean
#' (\eqn{\lambda}). The integral is over \eqn{u = \log(\lambda)}, where the
#' integrand has a single peak for the log-normal and Weibull distributions.
#' The peak is located first, and the integrand is centred and scaled by it.
#' Integrating over \eqn{\lambda} from zero to infinity instead lets
#' [stats::integrate()] miss the peak, or overflow, for large `x`.
#'
#' @inheritParams dpoislnorm
#' @param log_mixing A `function` for the log density of \eqn{u}.
#' @param grad_log_mixing A `function` for the derivative of `log_mixing`.
#'
#' @return A `numeric` density, or zero if it cannot be calculated.
#' @keywords internal
#' @noRd
.dpois_mixture <- function(x, log_mixing, grad_log_mixing) {
  log_integrand <- function(u) {
    x * u - exp(u) - lgamma(x + 1) + log_mixing(u)
  }
  # finite, as uniroot() warns about an infinite value for a large shape
  gradient <- function(u) max(x - exp(u) + grad_log_mixing(u), -1e300)

  tryCatch(
    {
      # the gradient is decreasing so has a single root at the peak
      peak <- stats::uniroot(
        gradient,
        interval = log(x + 0.5) + c(-1, 1),
        extendInt = "downX",
        tol = 1e-8
      )$root
      # width of the peak from the curvature
      eps <- 1e-4
      width <- sqrt(2 * eps / (gradient(peak - eps) - gradient(peak + eps)))
      log_max <- log_integrand(peak)
      scaled_integrand <- function(z) {
        exp(log_integrand(peak + width * z) - log_max)
      }
      # split at the peak as the two tails can differ in length
      area <- stats::integrate(scaled_integrand, -Inf, 0)$value +
        stats::integrate(scaled_integrand, 0, Inf)$value
      exp(log_max) * width * area
    },
    error = function(cnd) 0,
    warning = function(cnd) 0
  )
}
