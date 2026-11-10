import {
  type ArgumentsHost,
  type CallHandler,
  Catch,
  type ExceptionFilter,
  type ExecutionContext,
  HttpException,
  HttpStatus,
  Injectable,
  Logger,
  type NestInterceptor,
} from '@nestjs/common';
import { map, type Observable } from 'rxjs';

/**
 * Every response uses the iMoSyS envelope the app's ImosysAPI expects:
 *   success: { status: 1, data, msg: "OK" }
 *   failure: { status: 0, data: null, msg, code, issues? }
 * `code` (e.g. VERIFICATION_REQUIRED) is what the app switches on; `msg` is
 * the human sentence it can show.
 */
export interface Envelope<T> {
  status: 0 | 1;
  data: T | null;
  msg: string;
  code?: string;
  issues?: unknown;
}

@Injectable()
export class EnvelopeInterceptor implements NestInterceptor {
  intercept(_context: ExecutionContext, next: CallHandler): Observable<Envelope<unknown>> {
    return next
      .handle()
      .pipe(map((data: unknown) => ({ status: 1 as const, data: data ?? null, msg: 'OK' })));
  }
}

/** Codes for errors that didn't come from our own rules. */
const DEFAULT_CODES: Partial<Record<number, string>> = {
  [HttpStatus.BAD_REQUEST]: 'VALIDATION_FAILED',
  [HttpStatus.UNAUTHORIZED]: 'AUTH_REQUIRED',
  [HttpStatus.FORBIDDEN]: 'FORBIDDEN',
  [HttpStatus.NOT_FOUND]: 'NOT_FOUND',
  [HttpStatus.TOO_MANY_REQUESTS]: 'RATE_LIMITED',
};

@Catch()
export class ApiExceptionFilter implements ExceptionFilter {
  private readonly logger = new Logger(ApiExceptionFilter.name);

  catch(exception: unknown, host: ArgumentsHost) {
    const response = host
      .switchToHttp()
      .getResponse<{ status(code: number): { json(body: unknown): void } }>();

    if (exception instanceof HttpException) {
      const status = exception.getStatus();
      const body = exception.getResponse();
      const details = typeof body === 'object' && body !== null ? (body as Record<string, unknown>) : {};
      const message = details['message'];
      const envelope: Envelope<null> = {
        status: 0,
        data: null,
        msg:
          status === HttpStatus.TOO_MANY_REQUESTS
            ? 'Slow down a little and try again in a minute.'
            : Array.isArray(message)
              ? message.join(' ')
              : typeof message === 'string'
                ? message
                : exception.message,
        code:
          typeof details['code'] === 'string'
            ? details['code']
            : (DEFAULT_CODES[status] ?? 'ERROR'),
        ...(details['issues'] !== undefined && { issues: details['issues'] }),
      };
      response.status(status).json(envelope);
      return;
    }

    this.logger.error(exception);
    response.status(HttpStatus.INTERNAL_SERVER_ERROR).json({
      status: 0,
      data: null,
      msg: 'Something went wrong. Try again.',
      code: 'INTERNAL',
    } satisfies Envelope<null>);
  }
}
